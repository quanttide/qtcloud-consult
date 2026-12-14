// 两个 CLI 的 solution 输出对拍：同一份种子、同一串操作，qtcloud-consult 与
// qtconsult 的输出与退出码必须逐字节一致。
//
// 只在聚合检出里运行——单仓检出找不到 qtconsult 时跳过。数据面地址因端口不同
// 在输出里归一成 <provider> 后再比较。

package e2e_test

import (
	"bytes"
	"encoding/json"
	"os"
	"os/exec"
	"path/filepath"
	"runtime"
	"strings"
	"testing"

	consult "github.com/quanttide/quanttide-consult-toolkit/packages/go/pkg"
)

type parityStep struct {
	name     string
	args     []string
	wantCode int
}

type parityResult struct {
	output string
	code   int
}

func TestSolutionOutputParityWithQtconsult(t *testing.T) {
	root := repoRoot(t)
	qtconsultDir := filepath.Join(filepath.Dir(root), "qtconsult", "src", "cli")
	if _, err := os.Stat(filepath.Join(qtconsultDir, "Cargo.toml")); err != nil {
		t.Skipf("未找到 qtconsult 检出（%s），仅在聚合检出运行对拍", qtconsultDir)
	}

	providerBin := buildProvider(t, root, t.TempDir())
	qtcloudCLI := buildCLI(t, root)
	qtconsultCLI := buildQtconsultCLI(t, qtconsultDir)

	authRoot := fakeAuth(t)
	authBase := authRoot + "/qtcloud-auth"
	credsPath := writeCredentials(t, authBase)
	seed := paritySeed()

	newSolution := consult.Solution{
		ID:          "99999999-9999-4999-8999-999999999999",
		Name:        "e2e-parity-new",
		Title:       "对拍新方案",
		Description: "对拍新建",
		Content:     "## 方案\n\n对拍新建。",
	}
	updated := seed[1]
	updated.Title = "AI 编程（对拍）"
	updated.Description = "对拍更新"
	mismatch := updated
	mismatch.ID = "00000000-0000-4000-8000-000000000000"
	invalid := consult.Solution{
		ID:          "88888888-8888-4888-8888-888888888888",
		Name:        "broken",
		Title:       "",
		Description: "缺标题",
		Content:     "## 方案\n\n缺标题。",
	}

	newFile := writeSolution(t, newSolution)
	updatedFile := writeSolution(t, updated)
	mismatchFile := writeSolution(t, mismatch)
	invalidFile := writeSolution(t, invalid)
	missingFile := filepath.Join(t.TempDir(), "no-such-solution.json")

	steps := []parityStep{
		{name: "list", args: []string{"solution", "list"}, wantCode: 0},
		{name: "list --parent", args: []string{"solution", "list", "--parent", "devops-engineering"}, wantCode: 0},
		{name: "get by name", args: []string{"solution", "get", "vibe-coding"}, wantCode: 0},
		{name: "get by id", args: []string{"solution", "get", seed[0].ID}, wantCode: 0},
		{name: "get missing name", args: []string{"solution", "get", "no-such-solution"}, wantCode: 1},
		{name: "get missing id", args: []string{"solution", "get", "11111111-1111-4111-8111-111111111111"}, wantCode: 1},
		{name: "create", args: []string{"solution", "create", newFile}, wantCode: 0},
		{name: "create conflict", args: []string{"solution", "create", newFile}, wantCode: 1},
		{name: "update", args: []string{"solution", "update", "vibe-coding", updatedFile}, wantCode: 0},
		{name: "update id mismatch", args: []string{"solution", "update", "vibe-coding", mismatchFile}, wantCode: 1},
		{name: "create invalid", args: []string{"solution", "create", invalidFile}, wantCode: 1},
		{name: "delete by name", args: []string{"solution", "delete", "devops-engineering-delivery"}, wantCode: 0},
		{name: "delete missing", args: []string{"solution", "delete", "devops-engineering-delivery"}, wantCode: 1},
		{name: "create missing file", args: []string{"solution", "create", missingFile}, wantCode: 1},
	}

	cloudBase, cloudStop := startSeededProvider(t, providerBin, authRoot, seed)
	cloudResults := runParitySequence(t, qtcloudCLI, cloudBase, authBase, map[string]string{
		"QTCLOUD_CREDENTIALS": credsPath,
	}, steps)
	cloudStop()

	consultBase, consultStop := startSeededProvider(t, providerBin, authRoot, seed)
	consultResults := runParitySequence(t, qtconsultCLI, consultBase, authBase, map[string]string{
		"QTCONSULT_TOKEN": testToken,
	}, steps)
	consultStop()

	for i, step := range steps {
		cloud := normalizeProvider(cloudResults[i].output, cloudBase)
		other := normalizeProvider(consultResults[i].output, consultBase)
		if cloudResults[i].code != step.wantCode || consultResults[i].code != step.wantCode {
			t.Errorf("步骤 %q 退出码 = %d / %d，want %d\nqtcloud-consult:\n%s\nqtconsult:\n%s",
				step.name, cloudResults[i].code, consultResults[i].code, step.wantCode, cloud, other)
			continue
		}
		if cloud != other {
			t.Errorf("步骤 %q 输出不一致\nqtcloud-consult:\n%s\nqtconsult:\n%s", step.name, cloud, other)
		}
	}
}

func buildQtconsultCLI(t *testing.T, cliDir string) string {
	t.Helper()
	if _, err := exec.LookPath("cargo"); err != nil {
		t.Fatalf("对拍测试要 cargo 构建 qtconsult：%v", err)
	}
	target := filepath.Join(cliDir, "target")
	cmd := exec.Command("cargo", "build", "--quiet", "--locked", "--target-dir", target)
	cmd.Dir = cliDir
	if raw, err := cmd.CombinedOutput(); err != nil {
		t.Fatalf("构建 qtconsult 失败：%v\n%s", err, raw)
	}
	bin := filepath.Join(target, "debug", "qtconsult")
	if runtime.GOOS == "windows" {
		bin += ".exe"
	}
	if _, err := os.Stat(bin); err != nil {
		t.Fatalf("找不到 qtconsult 产物 %s：%v", bin, err)
	}
	return bin
}

func startSeededProvider(t *testing.T, providerBin, authRoot string, seed []consult.Solution) (string, func()) {
	t.Helper()
	storePath := filepath.Join(t.TempDir(), "solutions.json")
	raw, err := json.Marshal(seed)
	if err != nil {
		t.Fatalf("编码夹具方案失败：%v", err)
	}
	if err := os.WriteFile(storePath, raw, 0o600); err != nil {
		t.Fatalf("写种子存储失败：%v", err)
	}
	return startProvider(t, providerBin, storePath, authRoot)
}

func paritySeed() []consult.Solution {
	return []consult.Solution{
		{
			ID:          "6f1c2a9e-3b4d-4c8a-9e2f-7a5b1d3c6e8f",
			Name:        "devops-engineering",
			Title:       "DevOps 工程",
			Description: "工程交付摘要",
			Content:     "## 方案\n\n工程交付。",
		},
		{
			ID:          "857b440a-6949-40b3-955c-c9ded90be30c",
			Name:        "vibe-coding",
			Title:       "AI 编程",
			Description: "AI 编程摘要",
			Content:     "## 方案\n\nAI 编程。",
		},
		{
			ID:          "75439bbd-6949-40b3-955c-c9ded90be30c",
			Name:        "devops-engineering-delivery",
			Parent:      "devops-engineering",
			Title:       "交付",
			Description: "子方案摘要",
			Content:     "## 方案\n\n交付。",
		},
	}
}

func runParitySequence(t *testing.T, bin, base, authBase string, extra map[string]string, steps []parityStep) []parityResult {
	t.Helper()
	results := make([]parityResult, 0, len(steps))
	for _, step := range steps {
		args := append([]string{"--provider", base, "--auth", authBase}, step.args...)
		results = append(results, runCLIEnv(t, bin, extra, args...))
	}
	return results
}

func runCLIEnv(t *testing.T, bin string, extra map[string]string, args ...string) parityResult {
	t.Helper()
	cmd := exec.Command(bin, args...)
	cmd.Env = testEnv(extra)
	var out bytes.Buffer
	cmd.Stdout = &out
	cmd.Stderr = &out
	code := 0
	if err := cmd.Run(); err != nil {
		exitErr, ok := err.(*exec.ExitError)
		if !ok {
			t.Fatalf("运行 %s 失败：%v", bin, err)
		}
		code = exitErr.ExitCode()
	}
	return parityResult{output: out.String(), code: code}
}

func normalizeProvider(output, base string) string {
	return strings.ReplaceAll(output, base, "<provider>")
}
