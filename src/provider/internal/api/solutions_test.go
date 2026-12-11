package api

import (
	"encoding/json"
	"errors"
	"io"
	"net/http"
	"net/http/httptest"
	"path/filepath"
	"strings"
	"testing"

	"github.com/quanttide/qtcloud-consult-provider/internal/store"
	"github.com/quanttide/qtcloud-consult-provider/internal/version"
)

// stubRand 是桩随机源：按序吐固定字节，id 可预期，判据不依赖真随机。
type stubRand struct{ n byte }

func (s *stubRand) Read(p []byte) (int, error) {
	s.n++
	for i := range p {
		p[i] = s.n
	}
	return len(p), nil
}

// stubID 换上桩随机源，用例跑完还原。
func stubID(t *testing.T) {
	t.Helper()
	old := idRand
	idRand = &stubRand{}
	t.Cleanup(func() { idRand = old })
}

// newTestServer 起一个 file 驱动的服务，返回数据文件路径用于查落盘状态。
func newTestServer(t *testing.T) (*httptest.Server, string) {
	t.Helper()
	path := filepath.Join(t.TempDir(), "solutions.json")
	return newServer(t, path), path
}

func newServer(t *testing.T, path string) *httptest.Server {
	t.Helper()
	st, err := store.New(store.Config{Driver: "file", Path: path})
	if err != nil {
		t.Fatalf("store.New: %v", err)
	}
	state, err := NewState(st)
	if err != nil {
		t.Fatalf("NewState: %v", err)
	}
	return httptest.NewServer(Router(state))
}

// reload 从同一份数据文件重新起状态：断言的是落盘状态，不是响应文本。
func reload(t *testing.T, path string) *State {
	t.Helper()
	st, err := store.New(store.Config{Driver: "file", Path: path})
	if err != nil {
		t.Fatalf("store.New: %v", err)
	}
	state, err := NewState(st)
	if err != nil {
		t.Fatalf("重新加载落盘数据: %v", err)
	}
	return state
}

func request(t *testing.T, method, url, body string) (int, []byte) {
	t.Helper()
	req, err := http.NewRequest(method, url, strings.NewReader(body))
	if err != nil {
		t.Fatal(err)
	}
	req.Header.Set("Content-Type", "application/json")
	resp, err := http.DefaultClient.Do(req)
	if err != nil {
		t.Fatalf("%s %s: %v", method, url, err)
	}
	defer resp.Body.Close()
	raw, err := io.ReadAll(resp.Body)
	if err != nil {
		t.Fatalf("读响应体: %v", err)
	}
	return resp.StatusCode, raw
}

func decode[T any](t *testing.T, raw []byte) T {
	t.Helper()
	var v T
	if err := json.Unmarshal(raw, &v); err != nil {
		t.Fatalf("解析响应失败：%s（%v）", raw, err)
	}
	return v
}

// errorShape 断言错误体是统一形状 {"error":{"code","message"}}。
func errorShape(t *testing.T, raw []byte, wantCode string) {
	t.Helper()
	var payload struct {
		Error struct {
			Code    string `json:"code"`
			Message string `json:"message"`
		} `json:"error"`
	}
	if err := json.Unmarshal(raw, &payload); err != nil {
		t.Fatalf("错误体不是统一形状：%s", raw)
	}
	if payload.Error.Code != wantCode || payload.Error.Message == "" {
		t.Fatalf("错误体 = %s, want code=%q 且 message 非空", raw, wantCode)
	}
}

const sampleBody = `{
	"name": "DevOps 工程",
	"direction": "devops-engineering",
	"status": "wip",
	"summary": "GitHub 仓库 → Git tag → GitHub Actions → 上线位置",
	"steps": ["仓库", "tag", "Actions", "上线"],
	"source": "https://example.invalid/publish.md",
	"sourceLabel": "devops handbook"
}`

// 五个 CRUD 动作走一遍，每步都查落盘状态。
func TestSolutionCRUD(t *testing.T) {
	stubID(t)
	srv, path := newTestServer(t)
	defer srv.Close()

	// 建
	status, raw := request(t, http.MethodPost, srv.URL+"/solutions", sampleBody)
	if status != http.StatusCreated {
		t.Fatalf("POST /solutions = %d, %s", status, raw)
	}
	created := decode[Solution](t, raw)
	if created.ID != strings.Repeat("01", 8) {
		t.Fatalf("id = %q，桩随机源没用上", created.ID)
	}
	if created.CreatedAt == "" || created.CreatedAt != created.UpdatedAt {
		t.Fatalf("服务端时间戳没生成：createdAt=%q updatedAt=%q", created.CreatedAt, created.UpdatedAt)
	}
	if len(created.Steps) != 4 || created.Status != "wip" {
		t.Fatalf("提交字段没留住：steps=%v status=%q", created.Steps, created.Status)
	}
	if got := len(reload(t, path).items); got != 1 {
		t.Fatalf("落盘条数 = %d, want 1", got)
	}

	// 读列表
	status, raw = request(t, http.MethodGet, srv.URL+"/solutions", "")
	if status != http.StatusOK {
		t.Fatalf("GET /solutions = %d, %s", status, raw)
	}
	list := decode[[]Solution](t, raw)
	if len(list) != 1 || list[0].ID != created.ID {
		t.Fatalf("列表 = %+v", list)
	}

	// 读单条
	status, raw = request(t, http.MethodGet, srv.URL+"/solutions/"+created.ID, "")
	if status != http.StatusOK {
		t.Fatalf("GET /solutions/{id} = %d, %s", status, raw)
	}
	if got := decode[Solution](t, raw); got.Name != "DevOps 工程" {
		t.Fatalf("单条 = %+v", got)
	}

	// 改
	status, raw = request(t, http.MethodPut, srv.URL+"/solutions/"+created.ID, `{
		"name": "DevOps 工程 v2",
		"direction": "devops-engineering",
		"status": "draft",
		"summary": "改后的摘要",
		"steps": ["仓库", "tag"]
	}`)
	if status != http.StatusOK {
		t.Fatalf("PUT /solutions/{id} = %d, %s", status, raw)
	}
	updated := decode[Solution](t, raw)
	if updated.ID != created.ID || updated.CreatedAt != created.CreatedAt {
		t.Fatalf("改写动了 id 或 createdAt：%+v", updated)
	}
	if updated.Status != "draft" {
		t.Fatalf("status = %q, want draft", updated.Status)
	}
	onDisk := reload(t, path).items[created.ID]
	if onDisk.Name != "DevOps 工程 v2" || onDisk.Status != "draft" {
		t.Fatalf("落盘没更新：%+v", onDisk)
	}

	// 删
	status, raw = request(t, http.MethodDelete, srv.URL+"/solutions/"+created.ID, "")
	if status != http.StatusOK {
		t.Fatalf("DELETE /solutions/{id} = %d, %s", status, raw)
	}
	if got := decode[map[string]string](t, raw)["deleted"]; got != created.ID {
		t.Fatalf("删除回执 = %q, want %q", got, created.ID)
	}
	if got := len(reload(t, path).items); got != 0 {
		t.Fatalf("删完落盘还有 %d 条", got)
	}

	status, raw = request(t, http.MethodGet, srv.URL+"/solutions/"+created.ID, "")
	if status != http.StatusNotFound {
		t.Fatalf("删后再取 = %d, want 404", status)
	}
	errorShape(t, raw, "not_found")
}

// id 不存在：GET / PUT / DELETE 一律 404 统一错误体。
func TestMissingIDReturns404(t *testing.T) {
	stubID(t)
	srv, _ := newTestServer(t)
	defer srv.Close()

	cases := []struct {
		method string
		body   string
	}{
		{http.MethodGet, ""},
		{http.MethodPut, sampleBody},
		{http.MethodDelete, ""},
	}
	for _, tc := range cases {
		status, raw := request(t, tc.method, srv.URL+"/solutions/no-such-id", tc.body)
		if status != http.StatusNotFound {
			t.Fatalf("%s 不存在的 id = %d, want 404（%s）", tc.method, status, raw)
		}
		errorShape(t, raw, "not_found")
	}
}

// direction 精确过滤；没有命中时回空数组，不回 null。
func TestListFiltersByDirection(t *testing.T) {
	stubID(t)
	srv, _ := newTestServer(t)
	defer srv.Close()

	if status, raw := request(t, http.MethodPost, srv.URL+"/solutions", sampleBody); status != http.StatusCreated {
		t.Fatalf("POST = %d, %s", status, raw)
	}
	other := `{"name":"AI 办公平台选择","direction":"vibe-working","status":"draft","summary":"平台选型","steps":[]}`
	if status, raw := request(t, http.MethodPost, srv.URL+"/solutions", other); status != http.StatusCreated {
		t.Fatalf("POST = %d, %s", status, raw)
	}

	status, raw := request(t, http.MethodGet, srv.URL+"/solutions?direction=devops-engineering", "")
	if status != http.StatusOK {
		t.Fatalf("GET = %d, %s", status, raw)
	}
	list := decode[[]Solution](t, raw)
	if len(list) != 1 || list[0].Direction != "devops-engineering" {
		t.Fatalf("过滤结果 = %+v", list)
	}

	status, raw = request(t, http.MethodGet, srv.URL+"/solutions?direction=no-such-direction", "")
	if status != http.StatusOK {
		t.Fatalf("GET = %d, %s", status, raw)
	}
	if trimmed := strings.TrimSpace(string(raw)); trimmed != "[]" {
		t.Fatalf("无命中要回空数组，实际 = %s", trimmed)
	}
}

// 提交校验：status 只认 wip / draft，name 不能为空，JSON 坏了要 400。
func TestCreateValidation(t *testing.T) {
	stubID(t)
	srv, _ := newTestServer(t)
	defer srv.Close()

	cases := []struct {
		name string
		body string
		want string
	}{
		{"status 非法", `{"name":"方案","direction":"devops-engineering","status":"done"}`, "invalid_status"},
		{"name 空", `{"name":"  ","direction":"devops-engineering"}`, "invalid_name"},
		{"JSON 坏", `{"name":`, "bad_request"},
	}
	for _, tc := range cases {
		t.Run(tc.name, func(t *testing.T) {
			status, raw := request(t, http.MethodPost, srv.URL+"/solutions", tc.body)
			if status != http.StatusBadRequest {
				t.Fatalf("POST = %d, want 400（%s）", status, raw)
			}
			errorShape(t, raw, tc.want)
		})
	}
}

func TestVersionAndHealthz(t *testing.T) {
	srv, _ := newTestServer(t)
	defer srv.Close()

	status, raw := request(t, http.MethodGet, srv.URL+"/version", "")
	if status != http.StatusOK {
		t.Fatalf("GET /version = %d", status)
	}
	if got := decode[map[string]string](t, raw)["version"]; got != version.Version {
		t.Fatalf("version = %q, want %q", got, version.Version)
	}

	status, raw = request(t, http.MethodGet, srv.URL+"/healthz", "")
	if status != http.StatusOK || decode[map[string]string](t, raw)["status"] != "ok" {
		t.Fatalf("GET /healthz = %d %s", status, raw)
	}
}

// 读失败的存储不让进程起来：NewState 直接报错，不伪装成空清单。
type brokenStore struct{}

func (brokenStore) Load() ([]byte, bool, error) { return nil, false, errors.New("对象存储失联") }
func (brokenStore) Save([]byte) error           { return nil }

type corruptStore struct{ raw string }

func (s corruptStore) Load() ([]byte, bool, error) { return []byte(s.raw), true, nil }
func (corruptStore) Save([]byte) error             { return nil }

func TestNewStateFailsWhenReadFails(t *testing.T) {
	if _, err := NewState(brokenStore{}); err == nil {
		t.Fatal("读失败不能伪装成空存储，启动要失败")
	}
}

func TestNewStateFailsOnCorruptData(t *testing.T) {
	if _, err := NewState(corruptStore{raw: `{{`}); err == nil {
		t.Fatal("数据损坏要启动失败")
	}
}
