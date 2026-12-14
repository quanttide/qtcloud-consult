package api

import "net/http"

// WithNoStore 让所有 API 响应不被 HTTP 缓存：方案内容随时可改，读公开不等于可缓存。
func WithNoStore(next http.Handler) http.Handler {
	return http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		w.Header().Set("Cache-Control", "no-store")
		next.ServeHTTP(w, r)
	})
}
