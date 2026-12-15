package api

import (
	"net/http"
	"net/http/httptest"
	"testing"
)

// 浏览器端 lite / studio 与服务不同源，读要能跨域拿 JSON、写要能带 Authorization。
func TestWithCORSPassesPreflight(t *testing.T) {
	h := WithCORS(http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		t.Fatal("OPTIONS 预检不该进业务处理")
	}))

	req := httptest.NewRequest(http.MethodOptions, "/solutions", nil)
	req.Header.Set("Origin", "https://lite.consult.cloud.quanttide.com")
	rec := httptest.NewRecorder()
	h.ServeHTTP(rec, req)

	if rec.Code != http.StatusNoContent {
		t.Fatalf("预检状态码 = %d，要 204", rec.Code)
	}
	for _, k := range []string{"Access-Control-Allow-Origin", "Access-Control-Allow-Methods", "Access-Control-Allow-Headers"} {
		if rec.Header().Get(k) == "" {
			t.Fatalf("预检缺 %s", k)
		}
	}
	if got := rec.Header().Get("Access-Control-Allow-Headers"); got != "Content-Type, Authorization, If-Match" {
		t.Fatalf("Allow-Headers = %q，写接口要带 Authorization 与 If-Match", got)
	}
	if got := rec.Header().Get("Access-Control-Expose-Headers"); got != "ETag" {
		t.Fatalf("Expose-Headers = %q，浏览器端要能读到 ETag", got)
	}
}

func TestWithCORSHeadersOnNormalRequest(t *testing.T) {
	h := WithCORS(http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		w.WriteHeader(http.StatusOK)
		_, _ = w.Write([]byte("[]"))
	}))

	rec := httptest.NewRecorder()
	h.ServeHTTP(rec, httptest.NewRequest(http.MethodGet, "/solutions", nil))

	if rec.Code != http.StatusOK {
		t.Fatalf("状态码 = %d", rec.Code)
	}
	if rec.Header().Get("Access-Control-Allow-Origin") != "*" {
		t.Fatalf("普通请求也要带 Allow-Origin")
	}
}
