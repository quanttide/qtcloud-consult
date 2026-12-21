package api

import (
	"io"
	"net/http"
	"net/http/httptest"
	"net/url"
	"path/filepath"
	"strings"
	"testing"

	"github.com/quanttide/qtcloud-consult-provider/internal/store"
)

// newConsultationServer 起一个 file 驱动的服务，方案与咨询各落一个文件。
func newConsultationServer(t *testing.T) (*httptest.Server, string, string) {
	t.Helper()
	dir := t.TempDir()
	solutionsPath := filepath.Join(dir, "solutions.json")
	consultationsPath := filepath.Join(dir, "consultations.json")
	server := newConsultationServerAt(t, solutionsPath, consultationsPath)
	return server, solutionsPath, consultationsPath
}

func newConsultationServerAt(t *testing.T, solutionsPath, consultationsPath string) *httptest.Server {
	t.Helper()
	st, err := store.New(store.Config{Driver: "file", Path: solutionsPath})
	if err != nil {
		t.Fatalf("store.New(solutions): %v", err)
	}
	consultStore, err := store.New(store.Config{Driver: "file", Path: consultationsPath})
	if err != nil {
		t.Fatalf("store.New(consultations): %v", err)
	}
	state, err := NewStateWithConsultations(st, consultStore, newAuth(t))
	if err != nil {
		t.Fatalf("NewStateWithConsultations: %v", err)
	}
	return httptest.NewServer(WithNoStore(Router(state)))
}

// requestHeaders 用给定头部发请求，把响应头一起带回来。
func requestHeaders(t *testing.T, method, url, body string, headers map[string]string) (int, []byte, http.Header) {
	t.Helper()
	req, err := http.NewRequest(method, url, strings.NewReader(body))
	if err != nil {
		t.Fatal(err)
	}
	req.Header.Set("Content-Type", "application/json")
	for key, value := range headers {
		req.Header.Set(key, value)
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
	return resp.StatusCode, raw, resp.Header
}

const consultationBody = `{"question":"新秘书怎么快速弄清职责？","hope":"打开清单就知道今天跟进谁","background":"邮件里散着安排"}`

func TestConsultationsReadIsPublic(t *testing.T) {
	server, _, _ := newConsultationServer(t)
	defer server.Close()

	status, raw := requestAs(t, http.MethodGet, server.URL+"/consultations", "", "")
	if status != http.StatusOK {
		t.Fatalf("GET /consultations = %d, want 200", status)
	}
	if got := string(raw); got != "[]\n" && got != "[]" {
		t.Fatalf("空清单要回数组，got %q", got)
	}
}

func TestCreateConsultationRequiresIdentity(t *testing.T) {
	server, _, _ := newConsultationServer(t)
	defer server.Close()

	status, _ := requestAs(t, http.MethodPost, server.URL+"/consultations", consultationBody, "")
	if status != http.StatusUnauthorized {
		t.Fatalf("未登录 POST = %d, want 401", status)
	}
}

func TestCreateConsultationDefaultsPending(t *testing.T) {
	stubID(t)
	server, _, _ := newConsultationServer(t)
	defer server.Close()

	status, raw, headers := requestHeaders(t, http.MethodPost, server.URL+"/consultations", consultationBody, map[string]string{"Authorization": testToken})
	if status != http.StatusCreated {
		t.Fatalf("POST /consultations = %d, want 201；body=%s", status, raw)
	}
	created := decode[Consultation](t, raw)
	if created.Status != ConsultationPending {
		t.Fatalf("空状态要按待响应，got %q", created.Status)
	}
	if created.ID == "" {
		t.Fatal("服务端没生成 id")
	}
	if headers.Get("ETag") == "" {
		t.Fatal("创建响应要带 ETag")
	}
}

func TestConsultationValidation(t *testing.T) {
	server, _, _ := newConsultationServer(t)
	defer server.Close()

	cases := []struct {
		name string
		body string
	}{
		{"缺问题", `{"hope":"打开清单"}`},
		{"缺期望", `{"question":"怎么弄清职责？"}`},
		{"未知状态", `{"question":"怎么弄清职责？","hope":"打开清单","status":"flying"}`},
	}
	for _, tc := range cases {
		t.Run(tc.name, func(t *testing.T) {
			status, raw := request(t, http.MethodPost, server.URL+"/consultations", tc.body)
			if status != http.StatusBadRequest {
				t.Fatalf("POST %s = %d, want 400；body=%s", tc.name, status, raw)
			}
			if !strings.Contains(string(raw), "invalid_consultation") {
				t.Fatalf("错误码要是 invalid_consultation，got %s", raw)
			}
		})
	}
}

func TestConsultationLinksExistingSolution(t *testing.T) {
	server, _, _ := newConsultationServer(t)
	defer server.Close()

	// 先建一条方案。
	if status, raw := request(t, http.MethodPost, server.URL+"/solutions", `{"name":"devops-engineering","title":"DevOps 工程","content":"正文"}`); status != http.StatusCreated {
		t.Fatalf("建方案失败：%d %s", status, raw)
	}

	// 关联不存在的方案要拒绝。
	bad := `{"question":"怎么上线？","hope":"一条命令上线","solution":"no-such-solution"}`
	if status, raw := request(t, http.MethodPost, server.URL+"/consultations", bad); status != http.StatusBadRequest || !strings.Contains(string(raw), "关联的方案不存在") {
		t.Fatalf("关联不存在方案 = %d %s, want 400", status, raw)
	}

	// 关联存在的方案可以写。
	good := `{"question":"怎么上线？","hope":"一条命令上线","solution":"devops-engineering"}`
	if status, raw := request(t, http.MethodPost, server.URL+"/consultations", good); status != http.StatusCreated {
		t.Fatalf("关联存在方案 = %d %s, want 201", status, raw)
	}
}

func TestConsultationListFiltersAndOrder(t *testing.T) {
	stubID(t)
	server, _, _ := newConsultationServer(t)
	defer server.Close()

	request(t, http.MethodPost, server.URL+"/consultations", `{"question":"已解决的","hope":"结果","status":"resolved"}`)
	request(t, http.MethodPost, server.URL+"/consultations", `{"question":"待响应的","hope":"清单"}`)
	request(t, http.MethodPost, server.URL+"/consultations", `{"question":"实施中的","hope":"原型","status":"in_progress"}`)

	status, raw := requestAs(t, http.MethodGet, server.URL+"/consultations", "", "")
	if status != http.StatusOK {
		t.Fatalf("GET /consultations = %d", status)
	}
	list := decode[[]Consultation](t, raw)
	if len(list) != 3 {
		t.Fatalf("清单长度 = %d, want 3", len(list))
	}
	if list[0].Status != ConsultationPending || list[1].Status != ConsultationInProgress || list[2].Status != ConsultationResolved {
		t.Fatalf("排序未按待响应在前：%v", list)
	}

	status, raw = requestAs(t, http.MethodGet, server.URL+"/consultations?status=resolved", "", "")
	if status != http.StatusOK {
		t.Fatalf("status 过滤 = %d", status)
	}
	if filtered := decode[[]Consultation](t, raw); len(filtered) != 1 || filtered[0].Question != "已解决的" {
		t.Fatalf("status 过滤结果不对：%v", filtered)
	}
}

func TestConsultationFiltersOwnerAndUrgent(t *testing.T) {
	stubID(t)
	server, _, _ := newConsultationServer(t)
	defer server.Close()

	request(t, http.MethodPost, server.URL+"/consultations", `{"question":"小王的紧急","hope":"先处理","owner":"小王","urgent":true}`)
	request(t, http.MethodPost, server.URL+"/consultations", `{"question":"小李的普通","hope":"排队","owner":"小李"}`)

	status, raw := requestAs(t, http.MethodGet, server.URL+"/consultations?owner="+url.QueryEscape("小王"), "", "")
	if status != http.StatusOK {
		t.Fatalf("owner 过滤 = %d；body=%s", status, raw)
	}
	if filtered := decode[[]Consultation](t, raw); len(filtered) != 1 || filtered[0].Question != "小王的紧急" {
		t.Fatalf("owner 过滤结果不对：%v", filtered)
	}

	status, raw = requestAs(t, http.MethodGet, server.URL+"/consultations?urgent=true", "", "")
	if status != http.StatusOK {
		t.Fatalf("urgent 过滤 = %d；body=%s", status, raw)
	}
	if filtered := decode[[]Consultation](t, raw); len(filtered) != 1 || !filtered[0].Urgent {
		t.Fatalf("urgent 过滤结果不对：%v", filtered)
	}

	status, raw = requestAs(t, http.MethodGet, server.URL+"/consultations?urgent=maybe", "", "")
	if status != http.StatusBadRequest || !strings.Contains(string(raw), "invalid_query") {
		t.Fatalf("非法 urgent = %d %s, want 400 invalid_query", status, raw)
	}
}

func TestCreateConsultationFillsOwnerAndFeedbackAuthor(t *testing.T) {
	stubID(t)
	server, _, _ := newConsultationServer(t)
	defer server.Close()

	status, raw := request(t, http.MethodPost, server.URL+"/consultations", `{"question":"谁提的？","hope":"有归属","feedback":[{"result":"partial","note":"已答复"}]}`)
	if status != http.StatusCreated {
		t.Fatalf("POST = %d %s", status, raw)
	}
	created := decode[Consultation](t, raw)
	if created.Owner != "tester" {
		t.Fatalf("空 owner 要补调用方身份，got %q", created.Owner)
	}
	if len(created.Feedback) != 1 || created.Feedback[0].Author != "tester" {
		t.Fatalf("反馈作者要补调用方身份，got %+v", created.Feedback)
	}
}

func TestUpdateConsultationStampsFeedbackAuthor(t *testing.T) {
	stubID(t)
	server, _, _ := newConsultationServer(t)
	defer server.Close()

	status, raw := request(t, http.MethodPost, server.URL+"/consultations", consultationBody)
	if status != http.StatusCreated {
		t.Fatalf("POST = %d %s", status, raw)
	}
	created := decode[Consultation](t, raw)

	body := `{"question":"换过的问题","hope":"换过的期望","feedback":[{"result":"resolved","note":"好了"}]}`
	status, raw = requestWithHeaders(t, http.MethodPut, server.URL+"/consultations/"+created.ID, body, map[string]string{"Authorization": testToken})
	if status != http.StatusOK {
		t.Fatalf("PUT = %d %s", status, raw)
	}
	updated := decode[Consultation](t, raw)
	if len(updated.Feedback) != 1 || updated.Feedback[0].Author != "tester" {
		t.Fatalf("更新时反馈作者要补调用方身份，got %+v", updated.Feedback)
	}
}

func TestConsultationPersistenceAcrossReload(t *testing.T) {
	stubID(t)
	server, solutionsPath, consultationsPath := newConsultationServer(t)

	status, raw := request(t, http.MethodPost, server.URL+"/consultations", consultationBody)
	if status != http.StatusCreated {
		t.Fatalf("POST = %d %s", status, raw)
	}
	created := decode[Consultation](t, raw)
	server.Close()

	restarted := newConsultationServerAt(t, solutionsPath, consultationsPath)
	defer restarted.Close()

	status, raw = requestAs(t, http.MethodGet, restarted.URL+"/consultations/"+created.ID, "", "")
	if status != http.StatusOK {
		t.Fatalf("重启后 GET = %d, want 200；body=%s", status, raw)
	}
	if got := decode[Consultation](t, raw); got.ID != created.ID || got.Question != created.Question {
		t.Fatalf("重启后内容不一致：%+v", got)
	}
}

func TestConsultationETagConditionalUpdate(t *testing.T) {
	stubID(t)
	server, _, _ := newConsultationServer(t)
	defer server.Close()

	status, raw, headers := requestHeaders(t, http.MethodPost, server.URL+"/consultations", consultationBody, map[string]string{"Authorization": testToken})
	if status != http.StatusCreated {
		t.Fatalf("POST = %d %s", status, raw)
	}
	created := decode[Consultation](t, raw)
	firstETag := headers.Get("ETag")

	body := `{"question":"换过的问题","hope":"换过的期望"}`
	status, raw = requestWithHeaders(t, http.MethodPut, server.URL+"/consultations/"+created.ID, body, map[string]string{
		"Authorization": testToken,
		"If-Match":      firstETag,
	})
	if status != http.StatusOK {
		t.Fatalf("带对的 If-Match = %d, want 200；body=%s", status, raw)
	}

	// 拿旧 ETag 再改要 412。
	status, raw = requestWithHeaders(t, http.MethodPut, server.URL+"/consultations/"+created.ID, body, map[string]string{
		"Authorization": testToken,
		"If-Match":      firstETag,
	})
	if status != http.StatusPreconditionFailed {
		t.Fatalf("旧 ETag = %d, want 412；body=%s", status, raw)
	}
}

// requestWithHeaders 发带认证头的请求，返回状态码与响应体。
func requestWithHeaders(t *testing.T, method, url, body string, headers map[string]string) (int, []byte) {
	t.Helper()
	status, raw, _ := requestHeaders(t, method, url, body, headers)
	return status, raw
}

func TestConsultationStepsCreateAndLegacyPreserve(t *testing.T) {
	stubID(t)
	server, _, _ := newConsultationServer(t)
	defer server.Close()

	body := `{"question":"怎么弄清职责？","hope":"打开清单就知道","checks":[false,false],"steps":[" 列职责 ","", "建入口"]}`
	status, raw := request(t, http.MethodPost, server.URL+"/consultations", body)
	if status != http.StatusCreated {
		t.Fatalf("POST = %d %s", status, raw)
	}
	created := decode[Consultation](t, raw)
	if len(created.Steps) != 2 || created.Steps[0] != "列职责" || created.Steps[1] != "建入口" {
		t.Fatalf("steps 要去空白丢空行，got %+v", created.Steps)
	}

	// 旧客户端不传 steps：整条替换时沿用已有步骤。
	status, raw = request(t, http.MethodPut, server.URL+"/consultations/"+created.ID, `{"question":"改过的问题","hope":"改过的期望","checks":[true,false]}`)
	if status != http.StatusOK {
		t.Fatalf("PUT 旧客户端 = %d %s", status, raw)
	}
	updated := decode[Consultation](t, raw)
	if len(updated.Steps) != 2 || updated.Steps[0] != "列职责" {
		t.Fatalf("未传 steps 时应保留旧步骤，got %+v", updated.Steps)
	}

	// 明确传 steps 才替换；空数组表示清空。
	status, raw = request(t, http.MethodPut, server.URL+"/consultations/"+created.ID, `{"question":"改过的问题","hope":"改过的期望","steps":["新步骤"]}`)
	if status != http.StatusOK {
		t.Fatalf("PUT 带 steps = %d %s", status, raw)
	}
	if got := decode[Consultation](t, raw).Steps; len(got) != 1 || got[0] != "新步骤" {
		t.Fatalf("steps 应替换，got %+v", got)
	}

	status, raw = request(t, http.MethodPut, server.URL+"/consultations/"+created.ID, `{"question":"改过的问题","hope":"改过的期望","steps":[]}`)
	if status != http.StatusOK {
		t.Fatalf("PUT 清空 steps = %d %s", status, raw)
	}
	if got := decode[Consultation](t, raw).Steps; len(got) != 0 {
		t.Fatalf("空 steps 应清空，got %+v", got)
	}
}

func TestCreateConsultationDefaultsEmptySteps(t *testing.T) {
	stubID(t)
	server, _, _ := newConsultationServer(t)
	defer server.Close()

	status, raw := request(t, http.MethodPost, server.URL+"/consultations", consultationBody)
	if status != http.StatusCreated {
		t.Fatalf("POST = %d %s", status, raw)
	}
	if strings.Contains(string(raw), `"steps":null`) || !strings.Contains(string(raw), `"steps":[]`) {
		t.Fatalf("默认 steps 要回空数组，got %s", raw)
	}
}

func TestDeleteConsultation(t *testing.T) {
	stubID(t)
	server, _, _ := newConsultationServer(t)
	defer server.Close()

	status, raw := request(t, http.MethodPost, server.URL+"/consultations", consultationBody)
	if status != http.StatusCreated {
		t.Fatalf("POST = %d %s", status, raw)
	}
	created := decode[Consultation](t, raw)

	if status, _ := request(t, http.MethodDelete, server.URL+"/consultations/"+created.ID, ""); status != http.StatusOK {
		t.Fatalf("DELETE = %d, want 200", status)
	}
	if status, _ := requestAs(t, http.MethodGet, server.URL+"/consultations/"+created.ID, "", ""); status != http.StatusNotFound {
		t.Fatalf("删后 GET = %d, want 404", status)
	}
}
