package api

import "net/http"

// WithCORS 允许浏览器端跨域读写。
//
// lite 与 studio 和服务（FC）不同源，前端直接 fetch 需要 CORS；读接口公开、
// 写接口靠 Authorization 判身份，所以任意来源放行、放行 Content-Type 与 Authorization。
func WithCORS(next http.Handler) http.Handler {
	return http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		h := w.Header()
		h.Set("Access-Control-Allow-Origin", "*")
		h.Set("Access-Control-Allow-Methods", "GET, POST, PUT, DELETE, OPTIONS")
		h.Set("Access-Control-Allow-Headers", "Content-Type, Authorization, If-Match")
		h.Set("Access-Control-Expose-Headers", "ETag")
		if r.Method == http.MethodOptions {
			w.WriteHeader(http.StatusNoContent)
			return
		}
		next.ServeHTTP(w, r)
	})
}
