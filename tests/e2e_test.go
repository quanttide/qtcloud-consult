// Package e2e_test 是 qtcloud-consult 的跨组件验收测试。
//
// 一条完整的链路：合成方案夹具 → CLI solution create → provider 存取 →
// CLI solution list，中间穿插认证、校验、整条替换、删除与重启后仍在。测试
// 只在本机起进程，不碰生产数据面；落盘目录用 t.TempDir()，进程结束即清。
package e2e_test

import (
	"bytes"
	"encoding/json"
	"fmt"
	"io"
	"net"
	"net/http"
	"net/http/httptest"
	"net/url"
	"os"
	"os/exec"
	"path/filepath"
	"regexp"
	"runtime"
	"sort"
	"strings"
	"sync"
	"testing"
	"time"

	consult "github.com/quanttide/quanttide-consult-toolkit/packages/go/pkg"
)

// testToken 是假身份云唯一认的令牌；provider 与 CLI 都拿它当已登录。
const testToken = "test-token"

// bundle 是验收夹具清单的形状：{ "solutions": [...] }。
type bundle struct {
	Solutions []consult.Solution `json:"solutions"`
}

// apiError 是 provider 的统一错误体 {"error":{"code","message"}}。
type apiError struct {
	Error struct {
		Code    string `json:"code"`
		Message string `json:"message"`
	} `json:"error"`
}

// syncBuffer 收进程日志：os/exec 在另一个 goroutine 里写，读要加锁。
type syncBuffer struct {
	mu  sync.Mutex
	buf bytes.Buffer
}

func (b *syncBuffer) Write(p []byte) (int, error) {
	b.mu.Lock()
	defer b.mu.Unlock()
	return b.buf.Write(p)
}

func (b *syncBuffer) String() string {
	b.mu.Lock()
	defer b.mu.Unlock()
	return b.buf.String()
}

// TestConsultCloudEndToEnd 把整条链路走一遍，判据落在数据面状态与 CLI 输出上。
func TestConsultCloudEndToEnd(t *testing.T) {
	root := repoRoot(t)
	providerBin := buildProvider(t, root, t.TempDir())
	cliBin := buildCLI(t, root)

	authRoot := fakeAuth(t)
	authBase := authRoot + "/qtcloud-auth"
	storePath := filepath.Join(t.TempDir(), "solutions.json")

	base, stop := startProvider(t, providerBin, storePath, authRoot)

	seed := e2eSeed(t)
	credsPath := writeCredentials(t, authBase)

	// 阶段 1：空数据面。文件不存在当空存储起步，不能伪装成读失败。
	t.Log("阶段 1：空数据面")
	status, raw := call(t, http.MethodGet, base+"/solutions", nil, "")
	if status != http.StatusOK {
		t.Fatalf("空清单 GET /solutions = %d，want 200：%s", status, raw)
	}
	if got := len(decode[[]consult.Solution](t, raw)); got != 0 {
		t.Fatalf("空数据面应有 0 条，实际 %d 条", got)
	}

	// 阶段 2：读公开、写要认证。没令牌不能改数据。
	t.Log("阶段 2：写操作要认证")
	status, raw = call(t, http.MethodPost, base+"/solutions", seed.Solutions[0], "")
	if status != http.StatusUnauthorized {
		t.Fatalf("无令牌 POST /solutions = %d，want 401：%s", status, raw)
	}
	assertAPIError(t, raw, "authorization_required")

	// 阶段 3：CLI 逐条把夹具方案建到数据面。
	t.Log("阶段 3：CLI solution create 初次上架")
	var out string
	var err error
	for _, sol := range seed.Solutions {
		file := writeSolution(t, sol)
		out, err = runCLI(t, cliBin, credsPath, "--provider", base, "--auth", authBase, "solution", "create", file)
		if err != nil {
			t.Fatalf("CLI create %s 失败：%v\n%s", sol.Name, err, out)
		}
		want := fmt.Sprintf("已新建 %s（%s）", sol.Name, sol.ID)
		if !strings.Contains(out, want) {
			t.Fatalf("create %s 输出不含 %q：\n%s", sol.Name, want, out)
		}
	}

	// 阶段 4：CLI 单条读取，按 name 与按 id 认目标；不存在直接报错。
	t.Log("阶段 4：CLI solution get")
	target := seed.Solutions[0]
	for _, goal := range []string{target.Name, target.ID} {
		out, err = runCLI(t, cliBin, "", "--provider", base, "solution", "get", goal)
		if err != nil {
			t.Fatalf("CLI get %s 失败：%v\n%s", goal, err, out)
		}
		for _, want := range []string{
			"id:          " + target.ID,
			"name:        " + target.Name,
			"title:       " + target.Title,
		} {
			if !strings.Contains(out, want) {
				t.Fatalf("get %s 输出不含 %q：\n%s", goal, want, out)
			}
		}
	}
	out, err = runCLI(t, cliBin, "", "--provider", base, "solution", "get", "no-such-solution")
	if err == nil {
		t.Fatalf("不存在的 name 应报错：\n%s", out)
	}
	if !strings.Contains(out, "没有方案：no-such-solution") {
		t.Fatalf("get 不存在的方案应报「没有方案：no-such-solution」：\n%s", out)
	}

	// 阶段 5：清单与种子逐字段一致，按 name 排。
	t.Log("阶段 5：清单与种子一致")
	status, raw = call(t, http.MethodGet, base+"/solutions", nil, "")
	if status != http.StatusOK {
		t.Fatalf("GET /solutions = %d，want 200：%s", status, raw)
	}
	remote := decode[[]consult.Solution](t, raw)
	if len(remote) != len(seed.Solutions) {
		t.Fatalf("数据面 %d 条，种子 %d 条", len(remote), len(seed.Solutions))
	}
	if !sort.SliceIsSorted(remote, func(i, j int) bool { return remote[i].Name < remote[j].Name }) {
		t.Fatalf("GET /solutions 应按 name 排：%v", names(remote))
	}
	byID := make(map[string]consult.Solution, len(remote))
	for _, sol := range remote {
		byID[sol.ID] = sol
	}
	for _, want := range seed.Solutions {
		got, ok := byID[want.ID]
		if !ok {
			t.Fatalf("数据面缺方案 %s（%s）", want.ID, want.Name)
		}
		if got != want {
			t.Fatalf("方案 %s 不一致：\n got %+v\nwant %+v", want.Name, got, want)
		}
	}

	// 阶段 6：按 parent 精确过滤；查不到就是空，不报错。
	t.Log("阶段 6：按 parent 过滤")
	var child *consult.Solution
	for i := range seed.Solutions {
		if seed.Solutions[i].Parent != "" {
			child = &seed.Solutions[i]
			break
		}
	}
	if child == nil {
		t.Fatal("夹具应至少有一条子方案，才能验证 parent 过滤与删除")
	}
	wantChildren := 0
	for _, sol := range seed.Solutions {
		if sol.Parent == child.Parent {
			wantChildren++
		}
	}
	status, raw = call(t, http.MethodGet, base+"/solutions?parent="+url.QueryEscape(child.Parent), nil, "")
	if status != http.StatusOK {
		t.Fatalf("GET /solutions?parent = %d，want 200：%s", status, raw)
	}
	filtered := decode[[]consult.Solution](t, raw)
	if len(filtered) != wantChildren {
		t.Fatalf("parent=%s 应回 %d 条，实际 %d 条", child.Parent, wantChildren, len(filtered))
	}
	for _, sol := range filtered {
		if sol.Parent != child.Parent {
			t.Fatalf("parent 过滤混进了 %s（parent=%s）", sol.Name, sol.Parent)
		}
	}
	status, raw = call(t, http.MethodGet, base+"/solutions?parent=no-such-parent", nil, "")
	if status != http.StatusOK {
		t.Fatalf("未知 parent = %d，want 200：%s", status, raw)
	}
	if got := len(decode[[]consult.Solution](t, raw)); got != 0 {
		t.Fatalf("未知 parent 应回 0 条，实际 %d 条", got)
	}

	// 阶段 7：单条读得到；不存在回 404。
	t.Log("阶段 7：单条读取")
	status, raw = call(t, http.MethodGet, base+"/solutions/"+seed.Solutions[0].ID, nil, "")
	if status != http.StatusOK {
		t.Fatalf("GET 单条 = %d，want 200：%s", status, raw)
	}
	if got := decode[consult.Solution](t, raw); got != seed.Solutions[0] {
		t.Fatalf("单条读取不一致：\n got %+v\nwant %+v", got, seed.Solutions[0])
	}
	status, raw = call(t, http.MethodGet, base+"/solutions/00000000-0000-4000-8000-000000000000", nil, "")
	if status != http.StatusNotFound {
		t.Fatalf("不存在的 id = %d，want 404：%s", status, raw)
	}
	assertAPIError(t, raw, "not_found")

	// 阶段 8：校验与冲突。字段不合法 400，同 id 再建 409。
	t.Log("阶段 8：校验与冲突")
	status, raw = call(t, http.MethodPost, base+"/solutions", map[string]string{"name": "broken"}, testToken)
	if status != http.StatusBadRequest {
		t.Fatalf("缺字段 POST = %d，want 400：%s", status, raw)
	}
	assertAPIError(t, raw, "invalid_solution")
	status, raw = call(t, http.MethodPost, base+"/solutions", seed.Solutions[0], testToken)
	if status != http.StatusConflict {
		t.Fatalf("同 id 再建 = %d，want 409：%s", status, raw)
	}
	assertAPIError(t, raw, "conflict")

	// 阶段 9：整条替换走 CLI；文件 id 与目标不一致直接报错；接口契约 400。
	t.Log("阶段 9：CLI solution update 整条替换")
	updated := seed.Solutions[0]
	updated.Title += "（验收）"
	updated.Description = "验收测试改写过的摘要"
	out, err = runCLI(t, cliBin, credsPath, "--provider", base, "--auth", authBase,
		"solution", "update", seed.Solutions[0].Name, writeSolution(t, updated))
	if err != nil {
		t.Fatalf("CLI update 失败：%v\n%s", err, out)
	}
	if want := fmt.Sprintf("已替换 %s（%s）", updated.Name, updated.ID); !strings.Contains(out, want) {
		t.Fatalf("update 输出不含 %q：\n%s", want, out)
	}
	status, raw = call(t, http.MethodGet, base+"/solutions/"+updated.ID, nil, "")
	if got := decode[consult.Solution](t, raw); got != updated {
		t.Fatalf("替换后单条读取不一致：\n got %+v\nwant %+v", got, updated)
	}
	mismatch := updated
	mismatch.ID = "00000000-0000-4000-8000-000000000000"
	out, err = runCLI(t, cliBin, credsPath, "--provider", base, "--auth", authBase,
		"solution", "update", updated.Name, writeSolution(t, mismatch))
	if err == nil {
		t.Fatalf("文件 id 与目标不一致的 update 应报错：\n%s", out)
	}
	if !strings.Contains(out, "与目标") {
		t.Fatalf("id 不一致应报与目标不一致：\n%s", out)
	}
	status, raw = call(t, http.MethodPut, base+"/solutions/"+updated.ID, mismatch, testToken)
	if status != http.StatusBadRequest {
		t.Fatalf("body id 与路径不一致 = %d，want 400：%s", status, raw)
	}
	assertAPIError(t, raw, "invalid_id")

	// 阶段 10：CLI 删除一条子方案，读不到即 404。
	t.Log("阶段 10：CLI solution delete")
	victim := *child
	if victim.ID == updated.ID {
		t.Fatal("更新目标与删除目标撞了，种子结构不满足本用例")
	}
	out, err = runCLI(t, cliBin, credsPath, "--provider", base, "--auth", authBase,
		"solution", "delete", victim.Name)
	if err != nil {
		t.Fatalf("CLI delete 失败：%v\n%s", err, out)
	}
	if want := fmt.Sprintf("已删除 %s（%s）", victim.Name, victim.ID); !strings.Contains(out, want) {
		t.Fatalf("delete 输出不含 %q：\n%s", want, out)
	}
	status, raw = call(t, http.MethodGet, base+"/solutions/"+victim.ID, nil, "")
	if status != http.StatusNotFound {
		t.Fatalf("删除后读取 = %d，want 404：%s", status, raw)
	}
	assertAPIError(t, raw, "not_found")

	// 阶段 11：重启后数据仍在；落盘文件本身合法、按 id 排。
	t.Log("阶段 11：重启后仍在")
	stop()
	base, stop = startProvider(t, providerBin, storePath, authRoot)
	defer stop()

	status, raw = call(t, http.MethodGet, base+"/solutions", nil, "")
	if status != http.StatusOK {
		t.Fatalf("重启后 GET /solutions = %d，want 200：%s", status, raw)
	}
	restarted := decode[[]consult.Solution](t, raw)
	if len(restarted) != len(seed.Solutions)-1 {
		t.Fatalf("重启后应剩 %d 条，实际 %d 条", len(seed.Solutions)-1, len(restarted))
	}
	restartedByID := make(map[string]consult.Solution, len(restarted))
	for _, sol := range restarted {
		restartedByID[sol.ID] = sol
	}
	if got, ok := restartedByID[updated.ID]; !ok || got != updated {
		t.Fatalf("重启后更新过的方案不对：\n got %+v\nwant %+v", got, updated)
	}
	if _, ok := restartedByID[victim.ID]; ok {
		t.Fatalf("重启后被删的方案又出现了：%s", victim.Name)
	}
	stored := readStored(t, storePath)
	if len(stored) != len(restarted) {
		t.Fatalf("落盘 %d 条，接口 %d 条", len(stored), len(restarted))
	}
	if !sort.SliceIsSorted(stored, func(i, j int) bool { return stored[i].ID < stored[j].ID }) {
		t.Fatalf("落盘应按 id 排：%v", names(stored))
	}
	for _, sol := range stored {
		if err := sol.Validate(); err != nil {
			t.Fatalf("落盘方案 %s 不合法：%v", sol.Name, err)
		}
	}

	// 阶段 12：CLI solution list 读得到重启后的清单，读不需要令牌。
	t.Log("阶段 12：CLI solution list")
	out, err = runCLI(t, cliBin, "", "--provider", base, "solution", "list")
	if err != nil {
		t.Fatalf("CLI solution list 失败：%v\n%s", err, out)
	}
	header := fmt.Sprintf("%d 条方案（%s）", len(restarted), base)
	if !strings.Contains(out, header) {
		t.Fatalf("list 输出不含 %q：\n%s", header, out)
	}
	for _, sol := range restarted {
		if !strings.Contains(out, sol.Name) || !strings.Contains(out, sol.Title) {
			t.Fatalf("list 输出缺 %s（%s）：\n%s", sol.Name, sol.Title, out)
		}
	}

	// --parent 过滤与接口同口径；victim 已在阶段 10 删掉，少一条。
	out, err = runCLI(t, cliBin, "", "--provider", base, "solution", "list", "--parent", child.Parent)
	if err != nil {
		t.Fatalf("CLI solution list --parent 失败：%v\n%s", err, out)
	}
	if got, want := strings.Count(out, " — "), wantChildren-1; got != want {
		t.Fatalf("list --parent=%s 应回 %d 条，输出里有 %d 条：\n%s", child.Parent, want, got, out)
	}

	// 阶段 13：/version 与源码里的版本号一致。
	t.Log("阶段 13：版本号")
	status, raw = call(t, http.MethodGet, base+"/version", nil, "")
	if status != http.StatusOK {
		t.Fatalf("GET /version = %d，want 200：%s", status, raw)
	}
	if got, want := decode[map[string]string](t, raw)["version"], providerVersion(t, root); got != want {
		t.Fatalf("/version = %q，源码 %q", got, want)
	}
}

// TestVersionFilesAgree 让 VERSION 与 CHANGELOG 的版本节保持一致；
// 发布时 tag 由 tests/v<版本> 与这两处对齐。
func TestVersionFilesAgree(t *testing.T) {
	root := repoRoot(t)
	version := strings.TrimSpace(readFile(t, filepath.Join(root, "tests", "VERSION")))
	if version == "" {
		t.Fatal("tests/VERSION 为空")
	}
	changelog := readFile(t, filepath.Join(root, "tests", "CHANGELOG.md"))
	heading := "## [tests/v" + version + "]"
	if !strings.Contains(changelog, heading) {
		t.Fatalf("tests/CHANGELOG.md 缺 %q 一节", heading)
	}
}

// repoRoot 由测试文件位置反推仓库根：tests/ 的上一级。
func repoRoot(t *testing.T) string {
	t.Helper()
	_, file, _, ok := runtime.Caller(0)
	if !ok {
		t.Fatal("定位测试文件失败")
	}
	root := filepath.Dir(filepath.Dir(file))
	if _, err := os.Stat(filepath.Join(root, "src", "provider", "go.mod")); err != nil {
		t.Fatalf("tests/ 应在仓库根部：%v", err)
	}
	return root
}

// buildProvider 把 provider 编译到临时目录，不往仓库里落产物。
func buildProvider(t *testing.T, root, dir string) string {
	t.Helper()
	if _, err := exec.LookPath("go"); err != nil {
		t.Fatalf("验收测试要 Go 构建 provider：%v", err)
	}
	out := filepath.Join(dir, "qtcloud-consult-provider")
	if runtime.GOOS == "windows" {
		out += ".exe"
	}
	cmd := exec.Command("go", "build", "-o", out, "./cmd/server")
	cmd.Dir = filepath.Join(root, "src", "provider")
	if raw, err := cmd.CombinedOutput(); err != nil {
		t.Fatalf("构建 provider 失败：%v\n%s", err, raw)
	}
	return out
}

// buildCLI 用 cargo 构建 CLI；产物仍落在 src/cli/target（已在 .gitignore 里）。
func buildCLI(t *testing.T, root string) string {
	t.Helper()
	if _, err := exec.LookPath("cargo"); err != nil {
		t.Fatalf("验收测试要 cargo 构建 CLI：%v", err)
	}
	target := filepath.Join(root, "src", "cli", "target")
	cmd := exec.Command("cargo", "build", "--quiet", "--target-dir", target)
	cmd.Dir = filepath.Join(root, "src", "cli")
	if raw, err := cmd.CombinedOutput(); err != nil {
		t.Fatalf("构建 CLI 失败：%v\n%s", err, raw)
	}
	bin := filepath.Join(target, "debug", "qtcloud-consult")
	if runtime.GOOS == "windows" {
		bin += ".exe"
	}
	if _, err := os.Stat(bin); err != nil {
		t.Fatalf("找不到 CLI 产物 %s：%v", bin, err)
	}
	return bin
}

// fakeAuth 起一个假身份云：只有 /qtcloud-auth/userinfo 认 testToken。
func fakeAuth(t *testing.T) string {
	t.Helper()
	srv := httptest.NewServer(http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		if r.Method != http.MethodGet || r.URL.Path != "/qtcloud-auth/userinfo" ||
			r.Header.Get("Authorization") != "Bearer "+testToken {
			w.Header().Set("Content-Type", "application/json")
			w.WriteHeader(http.StatusUnauthorized)
			_, _ = io.WriteString(w, `{"error":"unauthorized"}`)
			return
		}
		w.Header().Set("Content-Type", "application/json")
		_, _ = io.WriteString(w, `{"sub":"u_test","username":"tester"}`)
	}))
	t.Cleanup(srv.Close)
	return srv.URL
}

// startProvider 以 file 驱动起 provider；返回基址与可重复调用的停止函数。
func startProvider(t *testing.T, bin, storePath, authRoot string) (string, func()) {
	t.Helper()
	addr := freeAddr(t)
	logs := &syncBuffer{}
	cmd := exec.Command(bin)
	cmd.Env = testEnv(map[string]string{
		"QTCLOUD_CONSULT_ADDR":         addr,
		"QTCLOUD_CONSULT_STORE_DRIVER": "file",
		"QTCLOUD_CONSULT_STORE_PATH":   storePath,
		"QTCLOUD_CONSULT_API_BASE_URL": authRoot,
	})
	cmd.Stdout = logs
	cmd.Stderr = logs
	if err := cmd.Start(); err != nil {
		t.Fatalf("启动 provider 失败：%v", err)
	}

	var once sync.Once
	stop := func() {
		once.Do(func() {
			if cmd.Process != nil {
				_ = cmd.Process.Kill()
			}
			_ = cmd.Wait()
		})
	}
	t.Cleanup(stop)

	base := "http://" + addr
	waitHealthy(t, base, logs)
	return base, stop
}

// freeAddr 借一个空闲端口再交回：测试串行跑，占用窗口很短。
func freeAddr(t *testing.T) string {
	t.Helper()
	ln, err := net.Listen("tcp", "127.0.0.1:0")
	if err != nil {
		t.Fatalf("找空闲端口失败：%v", err)
	}
	defer ln.Close()
	return ln.Addr().String()
}

// waitHealthy 等到 /healthz 回 200；起不来时把进程日志带出来。
func waitHealthy(t *testing.T, base string, logs *syncBuffer) {
	t.Helper()
	client := &http.Client{Timeout: 500 * time.Millisecond}
	deadline := time.Now().Add(10 * time.Second)
	for time.Now().Before(deadline) {
		resp, err := client.Get(base + "/healthz")
		if err == nil {
			_, _ = io.Copy(io.Discard, resp.Body)
			_ = resp.Body.Close()
			if resp.StatusCode == http.StatusOK {
				return
			}
		}
		time.Sleep(50 * time.Millisecond)
	}
	t.Fatalf("provider 未就绪：%s\n%s", base, logs.String())
}

// testEnv 清掉本机可能带的 provider / 存储环境变量，再注入测试要的几项。
// 不继承这些变量，用例才不会因本机的 OSS 配置而走错驱动。
func testEnv(extra map[string]string) []string {
	drop := map[string]bool{
		"CONFIG_PATH":         true,
		"QTCLOUD_CREDENTIALS": true,
	}
	out := make([]string, 0, len(os.Environ())+len(extra))
	for _, kv := range os.Environ() {
		key, _, ok := strings.Cut(kv, "=")
		if !ok {
			continue
		}
		if drop[key] || strings.HasPrefix(key, "QTCLOUD_CONSULT_") || strings.HasPrefix(key, "QTCLOUD_OSS_") || strings.HasPrefix(key, "QTCONSULT_") {
			continue
		}
		out = append(out, kv)
	}
	for key, value := range extra {
		out = append(out, key+"="+value)
	}
	return out
}

// call 发一个请求；body 非空时按 JSON 编码，token 非空时带 Bearer。
func call(t *testing.T, method, rawURL string, body any, token string) (int, []byte) {
	t.Helper()
	var reader io.Reader
	if body != nil {
		raw, err := json.Marshal(body)
		if err != nil {
			t.Fatalf("编码请求体失败：%v", err)
		}
		reader = bytes.NewReader(raw)
	}
	req, err := http.NewRequest(method, rawURL, reader)
	if err != nil {
		t.Fatalf("构造请求失败：%v", err)
	}
	if body != nil {
		req.Header.Set("Content-Type", "application/json")
	}
	if token != "" {
		req.Header.Set("Authorization", "Bearer "+token)
	}
	resp, err := http.DefaultClient.Do(req)
	if err != nil {
		t.Fatalf("%s %s：%v", method, rawURL, err)
	}
	defer resp.Body.Close()
	raw, err := io.ReadAll(resp.Body)
	if err != nil {
		t.Fatalf("读响应体失败：%v", err)
	}
	return resp.StatusCode, raw
}

func decode[T any](t *testing.T, raw []byte) T {
	t.Helper()
	var value T
	if err := json.Unmarshal(raw, &value); err != nil {
		t.Fatalf("解析响应失败：%s（%v）", raw, err)
	}
	return value
}

// assertAPIError 断言错误体是统一形状，且 code 是预期值。
func assertAPIError(t *testing.T, raw []byte, wantCode string) {
	t.Helper()
	var payload apiError
	if err := json.Unmarshal(raw, &payload); err != nil {
		t.Fatalf("错误体不是统一形状：%s", raw)
	}
	if payload.Error.Code != wantCode || strings.TrimSpace(payload.Error.Message) == "" {
		t.Fatalf("错误体 = %s，want code=%q 且 message 非空", raw, wantCode)
	}
}

// runCLI 跑一次命令行；creds 为空时清掉凭据变量（list 不需要令牌）。
func runCLI(t *testing.T, bin, creds string, args ...string) (string, error) {
	t.Helper()
	extra := map[string]string{}
	if creds != "" {
		extra["QTCLOUD_CREDENTIALS"] = creds
	}
	cmd := exec.Command(bin, args...)
	cmd.Env = testEnv(extra)
	var out bytes.Buffer
	cmd.Stdout = &out
	cmd.Stderr = &out
	err := cmd.Run()
	return out.String(), err
}

// writeSolution 把一条方案写成 CLI create / update 吃的单条 JSON 文件。
func writeSolution(t *testing.T, sol consult.Solution) string {
	t.Helper()
	raw, err := json.Marshal(sol)
	if err != nil {
		t.Fatalf("编码方案 %s 失败：%v", sol.Name, err)
	}
	path := filepath.Join(t.TempDir(), fmt.Sprintf("%s.json", sol.Name))
	if err := os.WriteFile(path, raw, 0o600); err != nil {
		t.Fatalf("写方案文件 %s 失败：%v", path, err)
	}
	return path
}

// writeCredentials 写一份共享凭据文件：身份云地址 → 令牌。
func writeCredentials(t *testing.T, issuer string) string {
	t.Helper()
	raw, err := json.Marshal(map[string]map[string]string{
		issuer: {"token": testToken},
	})
	if err != nil {
		t.Fatalf("编码凭据失败：%v", err)
	}
	path := filepath.Join(t.TempDir(), "credentials.json")
	if err := os.WriteFile(path, raw, 0o600); err != nil {
		t.Fatalf("写凭据失败：%v", err)
	}
	return path
}

// e2eSeed 是验收用的合成清单：覆盖顶层与子方案，不抄数据面上的方案。
func e2eSeed(t *testing.T) bundle {
	t.Helper()
	seed := bundle{Solutions: []consult.Solution{
		{
			ID:          "11111111-1111-4111-8111-111111111111",
			Name:        "alpha",
			Title:       "甲方案",
			Description: "甲方案摘要",
			Content:     "## 方案\n\n甲方案正文。",
		},
		{
			ID:          "22222222-2222-4222-8222-222222222222",
			Name:        "alpha-child",
			Parent:      "alpha",
			Title:       "甲子方案",
			Description: "甲子方案摘要",
			Content:     "## 方案\n\n甲子方案正文。",
		},
		{
			ID:          "33333333-3333-4333-8333-333333333333",
			Name:        "beta",
			Title:       "乙方案",
			Description: "乙方案摘要",
			Content:     "## 方案\n\n乙方案正文。",
		},
	}}
	if len(seed.Solutions) == 0 {
		t.Fatalf("夹具为空")
	}
	ids := make(map[string]bool, len(seed.Solutions))
	names := make(map[string]bool, len(seed.Solutions))
	for _, sol := range seed.Solutions {
		if err := sol.Validate(); err != nil {
			t.Fatalf("夹具方案 %s 不合法：%v", sol.Name, err)
		}
		if ids[sol.ID] {
			t.Fatalf("种子 id 重复：%s", sol.ID)
		}
		ids[sol.ID] = true
		if names[sol.Name] {
			t.Fatalf("种子 name 重复：%s", sol.Name)
		}
		names[sol.Name] = true
	}
	for _, sol := range seed.Solutions {
		if sol.Parent != "" && !names[sol.Parent] {
			t.Fatalf("子方案 %s 的父方案 %s 不在夹具里", sol.Name, sol.Parent)
		}
	}
	return seed
}

func readStored(t *testing.T, path string) []consult.Solution {
	t.Helper()
	var stored []consult.Solution
	if err := json.Unmarshal([]byte(readFile(t, path)), &stored); err != nil {
		t.Fatalf("解析落盘文件 %s 失败：%v", path, err)
	}
	return stored
}

func readFile(t *testing.T, path string) string {
	t.Helper()
	raw, err := os.ReadFile(path)
	if err != nil {
		t.Fatalf("读 %s 失败：%v", path, err)
	}
	return string(raw)
}

// providerVersion 读源码里的版本号，避免测试再抄一份版本。
func providerVersion(t *testing.T, root string) string {
	t.Helper()
	raw := readFile(t, filepath.Join(root, "src", "provider", "internal", "version", "version.go"))
	match := regexp.MustCompile(`var\s+Version\s*=\s*"([^"]+)"`).FindStringSubmatch(raw)
	if match == nil {
		t.Fatal("版本文件里找不到 var Version")
	}
	return match[1]
}

func names(solutions []consult.Solution) []string {
	out := make([]string, len(solutions))
	for i, sol := range solutions {
		out[i] = sol.Name
	}
	return out
}
