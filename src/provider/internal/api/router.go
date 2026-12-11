package api

import (
	"net/http"

	"github.com/quanttide/qtcloud-consult-provider/internal/version"
)

// Router 路由表（Go 1.22+ 方法 + 路径模式）。路径不带 /api/v1 一类前缀，
// 资源直挂根路径。
func Router(s *State) http.Handler {
	mux := http.NewServeMux()

	mux.HandleFunc("GET /healthz", handleHealthz)
	mux.HandleFunc("GET /version", handleVersion)

	mux.HandleFunc("GET /solutions", s.ListSolutions)
	mux.HandleFunc("POST /solutions", s.CreateSolution)
	mux.HandleFunc("GET /solutions/{id}", s.GetSolution)
	mux.HandleFunc("PUT /solutions/{id}", s.UpdateSolution)
	mux.HandleFunc("DELETE /solutions/{id}", s.DeleteSolution)

	return mux
}

// GET /healthz — 存活检查。
func handleHealthz(w http.ResponseWriter, _ *http.Request) {
	WriteJSON(w, map[string]string{"status": "ok"}, http.StatusOK)
}

// GET /version — 版本号。
func handleVersion(w http.ResponseWriter, _ *http.Request) {
	WriteJSON(w, map[string]string{"version": version.Version}, http.StatusOK)
}
