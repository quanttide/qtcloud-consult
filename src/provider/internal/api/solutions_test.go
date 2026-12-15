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

	"github.com/quanttide/quanttide-auth-toolkit/packages/go/pkg/identity"

	"github.com/quanttide/qtcloud-consult-provider/internal/store"
	"github.com/quanttide/qtcloud-consult-provider/internal/version"
)

// 测试用令牌：假身份云只认这一个，与真身份云的差别只在"谁来判"。
const testToken = "Bearer test"

// newAuth 起一个假身份云：/userinfo 对带 Bearer 的请求返回账号，其余 401。
func newAuth(t *testing.T) *identity.Client {
	t.Helper()
	srv := httptest.NewServer(http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		if r.URL.Path != "/userinfo" || r.Header.Get("Authorization") != testToken {
			w.WriteHeader(http.StatusUnauthorized)
			_, _ = w.Write([]byte(`{"error":"unauthorized"}`))
			return
		}
		w.Header().Set("Content-Type", "application/json")
		_, _ = w.Write([]byte(`{"sub":"u_test","username":"tester"}`))
	}))
	t.Cleanup(srv.Close)
	return identity.New(srv.URL)
}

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
	state, err := NewState(st, newAuth(t))
	if err != nil {
		t.Fatalf("NewState: %v", err)
	}
	return httptest.NewServer(WithNoStore(Router(state)))
}

// reload 从同一份数据文件重新起状态：断言的是落盘状态，不是响应文本。
func reload(t *testing.T, path string) *State {
	t.Helper()
	st, err := store.New(store.Config{Driver: "file", Path: path})
	if err != nil {
		t.Fatalf("store.New: %v", err)
	}
	state, err := NewState(st, newAuth(t))
	if err != nil {
		t.Fatalf("重新加载落盘数据: %v", err)
	}
	return state
}

func request(t *testing.T, method, url, body string) (int, []byte) {
	t.Helper()
	return requestAs(t, method, url, body, testToken)
}

// requestAs 用给定的 Authorization 头发请求；空串表示不带凭据。
func requestAs(t *testing.T, method, url, body, authorization string) (int, []byte) {
	t.Helper()
	req, err := http.NewRequest(method, url, strings.NewReader(body))
	if err != nil {
		t.Fatal(err)
	}
	req.Header.Set("Content-Type", "application/json")
	if authorization != "" {
		req.Header.Set("Authorization", authorization)
	}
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

// stubIDValue 是桩随机源产出的 id：字节全是 0x01，按 UUID v4 置位后长这样。
const stubIDValue = "01010101-0101-4101-8101-010101010101"

const sampleBody = `{
	"name": "devops-engineering",
	"title": "DevOps 工程",
	"description": "GitHub 仓库 → Git tag → GitHub Actions → 上线位置",
	"content": "## 需求\n\n发布总出事。\n\n## 验收\n\n- [ ] 一条命令上线"
}`

// 五个 CRUD 动作走一遍，每步都查落盘状态。
func TestSolutionCRUD(t *testing.T) {
	stubID(t)
	srv, path := newTestServer(t)
	defer srv.Close()

	// 建：不提交 id，服务端补 UUID
	status, raw := request(t, http.MethodPost, srv.URL+"/solutions", sampleBody)
	if status != http.StatusCreated {
		t.Fatalf("POST /solutions = %d, %s", status, raw)
	}
	created := decode[Solution](t, raw)
	if created.ID != stubIDValue {
		t.Fatalf("id = %q，桩随机源没用上或不是 UUID v4", created.ID)
	}
	if created.Name != "devops-engineering" || created.Title != "DevOps 工程" {
		t.Fatalf("提交字段没留住：%+v", created)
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
	if got := decode[Solution](t, raw); got.Title != "DevOps 工程" {
		t.Fatalf("单条 = %+v", got)
	}

	// 改：id 以路径为准
	status, raw = request(t, http.MethodPut, srv.URL+"/solutions/"+created.ID, `{
		"name": "devops-engineering",
		"title": "DevOps 工程 v2",
		"description": "改后的摘要",
		"content": "## 方案\n\n改了一版"
	}`)
	if status != http.StatusOK {
		t.Fatalf("PUT /solutions/{id} = %d, %s", status, raw)
	}
	updated := decode[Solution](t, raw)
	if updated.ID != created.ID {
		t.Fatalf("改写动了 id：%+v", updated)
	}
	if updated.Title != "DevOps 工程 v2" {
		t.Fatalf("title = %q, want DevOps 工程 v2", updated.Title)
	}
	onDisk := reload(t, path).items[created.ID]
	if onDisk.Title != "DevOps 工程 v2" || onDisk.Content != "## 方案\n\n改了一版" {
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

// 客户端自带合法 id 时按它落地；同 id 再建要 409。
func TestCreateWithClientID(t *testing.T) {
	srv, _ := newTestServer(t)
	defer srv.Close()

	body := `{"id":"11111111-2222-4333-8444-555555555555","name":"vibe-coding","title":"AI 编程","description":"摘要","content":"正文"}`
	status, raw := request(t, http.MethodPost, srv.URL+"/solutions", body)
	if status != http.StatusCreated {
		t.Fatalf("POST = %d, %s", status, raw)
	}
	if got := decode[Solution](t, raw).ID; got != "11111111-2222-4333-8444-555555555555" {
		t.Fatalf("id = %q, want 客户端给的那个", got)
	}

	status, raw = request(t, http.MethodPost, srv.URL+"/solutions", body)
	if status != http.StatusConflict {
		t.Fatalf("同 id 再建 = %d, want 409（%s）", status, raw)
	}
	errorShape(t, raw, "conflict")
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
		status, raw := request(t, tc.method, srv.URL+"/solutions/"+stubIDValue, tc.body)
		if status != http.StatusNotFound {
			t.Fatalf("%s 不存在的 id = %d, want 404（%s）", tc.method, status, raw)
		}
		errorShape(t, raw, "not_found")
	}
}

// parent 精确过滤；没有命中时回空数组，不回 null。
func TestListFiltersByParent(t *testing.T) {
	srv, _ := newTestServer(t)
	defer srv.Close()

	parent := `{"name":"devops-engineering","title":"DevOps 工程","description":"摘要","content":"正文"}`
	if status, raw := request(t, http.MethodPost, srv.URL+"/solutions", parent); status != http.StatusCreated {
		t.Fatalf("POST = %d, %s", status, raw)
	}
	child := `{"name":"devops-engineering-lifecycle-delivery","parent":"devops-engineering","title":"生命周期与交付","description":"摘要","content":"正文"}`
	if status, raw := request(t, http.MethodPost, srv.URL+"/solutions", child); status != http.StatusCreated {
		t.Fatalf("POST = %d, %s", status, raw)
	}

	status, raw := request(t, http.MethodGet, srv.URL+"/solutions?parent=devops-engineering", "")
	if status != http.StatusOK {
		t.Fatalf("GET = %d, %s", status, raw)
	}
	list := decode[[]Solution](t, raw)
	if len(list) != 1 || list[0].Name != "devops-engineering-lifecycle-delivery" {
		t.Fatalf("过滤结果 = %+v", list)
	}

	status, raw = request(t, http.MethodGet, srv.URL+"/solutions?parent=no-such-parent", "")
	if status != http.StatusOK {
		t.Fatalf("GET = %d, %s", status, raw)
	}
	if trimmed := strings.TrimSpace(string(raw)); trimmed != "[]" {
		t.Fatalf("无命中要回空数组，实际 = %s", trimmed)
	}
}

// 校验交给标准库：必填、UUID 格式、子方案命名前缀；JSON 坏了要 400。
func TestCreateValidation(t *testing.T) {
	srv, _ := newTestServer(t)
	defer srv.Close()

	cases := []struct {
		name string
		body string
		want string
	}{
		{"title 空", `{"name":"devops-engineering","description":"摘要","content":"正文"}`, "invalid_solution"},
		{"content 空", `{"name":"devops-engineering","title":"DevOps 工程","description":"摘要"}`, "invalid_solution"},
		{"id 不是 UUID", `{"id":"abc","name":"devops-engineering","title":"DevOps 工程","description":"摘要","content":"正文"}`, "invalid_solution"},
		{"子方案名没带父前缀", `{"name":"lifecycle-delivery","parent":"devops-engineering","title":"生命周期","description":"摘要","content":"正文"}`, "invalid_solution"},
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

// 请求体必须是恰好一个 JSON 对象：空体、非对象根、类型错、多个根值都拒。
func TestCreateRejectsInvalidJSONShapes(t *testing.T) {
	srv, _ := newTestServer(t)
	defer srv.Close()

	valid := `{"name":"a","title":"A","content":"C"}`
	cases := []struct {
		name string
		body string
	}{
		{"空请求体", ""},
		{"根不是对象", `[]`},
		{"根是 null", `null`},
		{"字段类型错", `{"name":"a","title":1,"content":"C"}`},
		{"多个根值", valid + valid},
		{"尾随内容", valid + " trailing"},
	}
	for _, tc := range cases {
		t.Run(tc.name, func(t *testing.T) {
			status, raw := request(t, http.MethodPost, srv.URL+"/solutions", tc.body)
			if status != http.StatusBadRequest {
				t.Fatalf("POST = %d, want 400（%s）", status, raw)
			}
			errorShape(t, raw, "bad_request")
		})
	}
}

// 未知字段忽略，不禁掉未来版本可能多带的字段。
func TestCreateIgnoresUnknownFields(t *testing.T) {
	stubID(t)
	srv, _ := newTestServer(t)
	defer srv.Close()

	body := `{"name":"a","title":"A","content":"C","unknown":true}`
	status, raw := request(t, http.MethodPost, srv.URL+"/solutions", body)
	if status != http.StatusCreated {
		t.Fatalf("POST = %d, want 201（%s）", status, raw)
	}
}

// 请求体超过上限回 413，不无界读入。
func TestCreateRejectsOversizedBody(t *testing.T) {
	srv, _ := newTestServer(t)
	defer srv.Close()

	body := `{"name":"a","title":"A","content":"` + strings.Repeat("x", maxBodyBytes) + `"}`
	status, raw := request(t, http.MethodPost, srv.URL+"/solutions", body)
	if status != http.StatusRequestEntityTooLarge {
		t.Fatalf("POST = %d, want 413（%s）", status, raw)
	}
	errorShape(t, raw, "payload_too_large")
}

// API 响应不带缓存：方案内容随时可改，读公开不等于可缓存。
func TestResponsesDisableCaching(t *testing.T) {
	srv, _ := newTestServer(t)
	defer srv.Close()

	resp, err := http.Get(srv.URL + "/solutions")
	if err != nil {
		t.Fatal(err)
	}
	defer resp.Body.Close()
	if got := resp.Header.Get("Cache-Control"); got != "no-store" {
		t.Fatalf("Cache-Control = %q, want no-store", got)
	}
}

// PUT 时 body 里的 id 与路径不一致要拒绝，不能让一条记录被悄悄换 id。
func TestUpdateRejectsMismatchedID(t *testing.T) {
	stubID(t)
	srv, _ := newTestServer(t)
	defer srv.Close()

	if status, raw := request(t, http.MethodPost, srv.URL+"/solutions", sampleBody); status != http.StatusCreated {
		t.Fatalf("POST = %d, %s", status, raw)
	}
	status, raw := request(t, http.MethodPut, srv.URL+"/solutions/"+stubIDValue, `{
		"id":"11111111-2222-4333-8444-555555555555",
		"name":"devops-engineering","title":"t","description":"d","content":"c"
	}`)
	if status != http.StatusBadRequest {
		t.Fatalf("PUT 不一致 id = %d, want 400（%s）", status, raw)
	}
	errorShape(t, raw, "invalid_id")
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

// 写要认证：不带令牌、令牌无效一律 401，且什么都没写进去。
func TestWriteRequiresIdentity(t *testing.T) {
	stubID(t)
	srv, path := newTestServer(t)
	defer srv.Close()

	writes := []struct {
		method string
		url    string
		body   string
	}{
		{http.MethodPost, "/solutions", sampleBody},
		{http.MethodPut, "/solutions/" + stubIDValue, sampleBody},
		{http.MethodDelete, "/solutions/" + stubIDValue, ""},
	}
	for _, tc := range writes {
		status, raw := requestAs(t, tc.method, srv.URL+tc.url, tc.body, "")
		if status != http.StatusUnauthorized {
			t.Fatalf("%s 不带令牌 = %d, want 401（%s）", tc.method, status, raw)
		}
		errorShape(t, raw, "authorization_required")

		status, raw = requestAs(t, tc.method, srv.URL+tc.url, tc.body, "Bearer wrong")
		if status != http.StatusUnauthorized {
			t.Fatalf("%s 令牌无效 = %d, want 401（%s）", tc.method, status, raw)
		}
		errorShape(t, raw, "authorization_required")
	}
	if got := len(reload(t, path).items); got != 0 {
		t.Fatalf("认证失败还写了数据：%d 条", got)
	}
}

// 读公开：列表、单条都不带令牌也 200。
func TestReadIsPublic(t *testing.T) {
	stubID(t)
	srv, _ := newTestServer(t)
	defer srv.Close()

	if status, raw := request(t, http.MethodPost, srv.URL+"/solutions", sampleBody); status != http.StatusCreated {
		t.Fatalf("POST = %d, %s", status, raw)
	}
	for _, path := range []string{"/solutions", "/solutions/" + stubIDValue} {
		status, raw := requestAs(t, http.MethodGet, srv.URL+path, "", "")
		if status != http.StatusOK {
			t.Fatalf("GET %s 不带令牌 = %d, want 200（%s）", path, status, raw)
		}
	}
}

// 身份云说令牌撤销/过期时，要回专门的错误码，别让人以为是密码错了。
func TestAuthErrorMapping(t *testing.T) {
	cases := []struct {
		name     string
		code     string
		wantCode string
	}{
		{"撤销", "token_revoked", "token_revoked"},
		{"过期", "token_expired", "token_expired"},
	}
	for _, tc := range cases {
		t.Run(tc.name, func(t *testing.T) {
			auth := httptest.NewServer(http.HandlerFunc(func(w http.ResponseWriter, _ *http.Request) {
				w.WriteHeader(http.StatusUnauthorized)
				_, _ = w.Write([]byte(`{"error":"` + tc.code + `"}`))
			}))
			defer auth.Close()

			path := filepath.Join(t.TempDir(), "solutions.json")
			st, err := store.New(store.Config{Driver: "file", Path: path})
			if err != nil {
				t.Fatalf("store.New: %v", err)
			}
			state, err := NewState(st, identity.New(auth.URL))
			if err != nil {
				t.Fatalf("NewState: %v", err)
			}
			srv := httptest.NewServer(WithNoStore(Router(state)))
			defer srv.Close()

			req, err := http.NewRequest(http.MethodPost, srv.URL+"/solutions", strings.NewReader(sampleBody))
			if err != nil {
				t.Fatal(err)
			}
			req.Header.Set("Content-Type", "application/json")
			req.Header.Set("Authorization", testToken)
			resp, err := http.DefaultClient.Do(req)
			if err != nil {
				t.Fatal(err)
			}
			raw, err := io.ReadAll(resp.Body)
			resp.Body.Close()
			if err != nil {
				t.Fatal(err)
			}
			if resp.StatusCode != http.StatusUnauthorized {
				t.Fatalf("POST = %d, want 401（%s）", resp.StatusCode, raw)
			}
			if got := resp.Header.Get("WWW-Authenticate"); !strings.Contains(got, `error="invalid_token"`) {
				t.Fatalf("WWW-Authenticate = %q", got)
			}
			errorShape(t, raw, tc.wantCode)
		})
	}
}

// 身份云挂了：502 且不放行——身份判定不本地化。
func TestAuthUpstreamDown(t *testing.T) {
	path := filepath.Join(t.TempDir(), "solutions.json")
	st, err := store.New(store.Config{Driver: "file", Path: path})
	if err != nil {
		t.Fatalf("store.New: %v", err)
	}
	state, err := NewState(st, identity.New("http://127.0.0.1:1"))
	if err != nil {
		t.Fatalf("NewState: %v", err)
	}
	srv := httptest.NewServer(WithNoStore(Router(state)))
	defer srv.Close()

	status, raw := request(t, http.MethodPost, srv.URL+"/solutions", sampleBody)
	if status != http.StatusBadGateway {
		t.Fatalf("POST = %d, want 502（%s）", status, raw)
	}
	errorShape(t, raw, "auth_upstream_unavailable")
}

// 读失败的存储不让进程起来：NewState 直接报错，不伪装成空清单。
type brokenStore struct{}

func (brokenStore) Load() ([]byte, bool, error) { return nil, false, errors.New("对象存储失联") }
func (brokenStore) Save([]byte) error           { return nil }

type corruptStore struct{ raw string }

func (s corruptStore) Load() ([]byte, bool, error) { return []byte(s.raw), true, nil }
func (corruptStore) Save([]byte) error             { return nil }

func TestNewStateFailsWhenReadFails(t *testing.T) {
	if _, err := NewState(brokenStore{}, newAuth(t)); err == nil {
		t.Fatal("读失败不能伪装成空存储，启动要失败")
	}
}

func TestNewStateFailsOnCorruptData(t *testing.T) {
	if _, err := NewState(corruptStore{raw: `{{`}, newAuth(t)); err == nil {
		t.Fatal("数据损坏要启动失败")
	}
}

// 落盘里有一条不合约（缺 title）的记录，启动就要失败，别带病跑。
func TestNewStateFailsOnInvalidRecord(t *testing.T) {
	raw := `[{"id":"11111111-2222-4333-8444-555555555555","name":"x","description":"d","content":"c"}]`
	if _, err := NewState(corruptStore{raw: raw}, newAuth(t)); err == nil {
		t.Fatal("落盘记录不合约要启动失败")
	}
}

// conditionalRequest 以给定 Authorization 与可选 If-Match 发请求，返回状态码、
// ETag 与响应体。
func conditionalRequest(t *testing.T, method, url, body, ifMatch string) (int, string, []byte) {
	t.Helper()
	req, err := http.NewRequest(method, url, strings.NewReader(body))
	if err != nil {
		t.Fatal(err)
	}
	req.Header.Set("Content-Type", "application/json")
	req.Header.Set("Authorization", testToken)
	if ifMatch != "" {
		req.Header.Set("If-Match", ifMatch)
	}
	resp, err := http.DefaultClient.Do(req)
	if err != nil {
		t.Fatalf("%s %s: %v", method, url, err)
	}
	defer resp.Body.Close()
	raw, err := io.ReadAll(resp.Body)
	if err != nil {
		t.Fatalf("读响应体: %v", err)
	}
	return resp.StatusCode, resp.Header.Get("ETag"), raw
}

// 条件更新：GET 拿 ETag，PUT 带对的 If-Match 才成功；别人先改过的旧 ETag 回 412
// 且不覆盖内容；不带 If-Match 的老客户端照旧能写。
func TestConditionalUpdate(t *testing.T) {
	srv, path := newTestServer(t)
	defer srv.Close()

	createdStatus, createdETag, raw := conditionalRequest(t, http.MethodPost, srv.URL+"/solutions", sampleBody, "")
	if createdStatus != http.StatusCreated {
		t.Fatalf("POST /solutions = %d, %s", createdStatus, raw)
	}
	created := decode[Solution](t, raw)
	if createdETag == "" {
		t.Fatal("新建响应要带 ETag")
	}
	url := srv.URL + "/solutions/" + created.ID

	getStatus, etag, raw := conditionalRequest(t, http.MethodGet, url, "", "")
	if getStatus != http.StatusOK {
		t.Fatalf("GET /solutions/{id} = %d, %s", getStatus, raw)
	}
	if etag == "" || etag != createdETag {
		t.Fatalf("GET 响应 ETag = %q，要与新建时的一致 %q", etag, createdETag)
	}

	// 带对的 If-Match：成功，ETag 变了
	putStatus, newETag, raw := conditionalRequest(t, http.MethodPut, url, `{
		"name": "devops-engineering",
		"title": "DevOps 工程 v2",
		"description": "",
		"content": "## 方案\n\n第一版"
	}`, etag)
	if putStatus != http.StatusOK {
		t.Fatalf("带对的 If-Match PUT = %d, %s", putStatus, raw)
	}
	if newETag == "" || newETag == etag {
		t.Fatalf("改完 ETag 要变：old=%q new=%q", etag, newETag)
	}

	// 用旧 ETag 再写：412，内容保持上一版
	staleStatus, _, raw := conditionalRequest(t, http.MethodPut, url, `{
		"name": "devops-engineering",
		"title": "被别人覆盖的标题",
		"description": "",
		"content": "## 方案\n\n被别人覆盖的正文"
	}`, etag)
	if staleStatus != http.StatusPreconditionFailed {
		t.Fatalf("旧 If-Match PUT = %d, want 412", staleStatus)
	}
	errorShape(t, raw, "precondition_failed")
	if onDisk := reload(t, path).items[created.ID]; onDisk.Title != "DevOps 工程 v2" || onDisk.Content != "## 方案\n\n第一版" {
		t.Fatalf("412 不该改写内容：%+v", onDisk)
	}

	// 不带 If-Match：老客户端照旧整条替换
	unconditionalStatus, _, raw := conditionalRequest(t, http.MethodPut, url, `{
		"name": "devops-engineering",
		"title": "DevOps 工程 v3",
		"description": "",
		"content": "## 方案\n\n强制覆盖"
	}`, "")
	if unconditionalStatus != http.StatusOK {
		t.Fatalf("不带 If-Match PUT = %d, %s", unconditionalStatus, raw)
	}
	if onDisk := reload(t, path).items[created.ID]; onDisk.Title != "DevOps 工程 v3" {
		t.Fatalf("不带 If-Match 时内容没更新：%+v", onDisk)
	}
}
