package api

import (
	"encoding/json"
	"log/slog"
	"net/http"
	"sort"
	"strings"
)

// prepare 校验并规整客户端提交的字段，剔除服务端才作数的 id 与时间戳。
func prepare(in Solution) (Solution, *Error) {
	var out Solution

	out.Name = strings.TrimSpace(in.Name)
	if out.Name == "" {
		return out, &Error{Status: http.StatusBadRequest, Code: "invalid_name", Message: "name 不能为空"}
	}
	out.Direction = strings.TrimSpace(in.Direction)

	out.Status = strings.TrimSpace(in.Status)
	if out.Status == "" {
		out.Status = "wip"
	}
	if out.Status != "wip" && out.Status != "draft" {
		return out, &Error{Status: http.StatusBadRequest, Code: "invalid_status",
			Message: "status 只能是 wip 或 draft"}
	}

	out.Summary = in.Summary
	out.Steps = in.Steps
	if out.Steps == nil {
		out.Steps = []string{}
	}
	out.Source = strings.TrimSpace(in.Source)
	out.SourceLabel = strings.TrimSpace(in.SourceLabel)
	return out, nil
}

// Error 是 API 层错误：状态码 + 统一错误体的 code/message。
type Error struct {
	Status  int
	Code    string
	Message string
}

func (e *Error) Error() string { return e.Code + ": " + e.Message }

func writeAPIError(w http.ResponseWriter, err *Error) {
	WriteError(w, err.Code, err.Message, err.Status)
}

// internalError 记日志、回统一错误体，细节不出服务端。
func internalError(w http.ResponseWriter, msg string, err error) {
	slog.Error(msg, "err", err)
	WriteError(w, "internal", "服务内部错误", http.StatusInternalServerError)
}

// ListSolutions GET /solutions?direction= — 列方案，direction 精确过滤。
func (s *State) ListSolutions(w http.ResponseWriter, r *http.Request) {
	direction := r.URL.Query().Get("direction")

	s.mu.Lock()
	out := make([]Solution, 0, len(s.items))
	for _, sol := range s.items {
		if direction != "" && sol.Direction != direction {
			continue
		}
		out = append(out, sol)
	}
	s.mu.Unlock()

	// 新的在前，同一秒落的按 id 兜底，顺序稳定。
	sort.Slice(out, func(i, j int) bool {
		if out[i].CreatedAt != out[j].CreatedAt {
			return out[i].CreatedAt > out[j].CreatedAt
		}
		return out[i].ID < out[j].ID
	})
	WriteJSON(w, out, http.StatusOK)
}

// CreateSolution POST /solutions — 新建，id 与时间戳服务端生成。
func (s *State) CreateSolution(w http.ResponseWriter, r *http.Request) {
	var in Solution
	if err := json.NewDecoder(r.Body).Decode(&in); err != nil {
		WriteError(w, "bad_request", "请求体不是合法 JSON", http.StatusBadRequest)
		return
	}
	sol, apiErr := prepare(in)
	if apiErr != nil {
		writeAPIError(w, apiErr)
		return
	}
	id, err := newID()
	if err != nil {
		internalError(w, "生成 id 失败", err)
		return
	}
	now := nowRFC3339()
	sol.ID, sol.CreatedAt, sol.UpdatedAt = id, now, now

	s.mu.Lock()
	s.items[sol.ID] = sol
	if err := s.persistLocked(); err != nil {
		delete(s.items, sol.ID)
		s.mu.Unlock()
		internalError(w, "保存 solutions 失败", err)
		return
	}
	s.mu.Unlock()

	WriteJSON(w, sol, http.StatusCreated)
}

// GetSolution GET /solutions/{id} — 单条，id 不存在回 404。
func (s *State) GetSolution(w http.ResponseWriter, r *http.Request) {
	sol, ok := s.get(r.PathValue("id"))
	if !ok {
		WriteError(w, "not_found", "方案不存在", http.StatusNotFound)
		return
	}
	WriteJSON(w, sol, http.StatusOK)
}

// UpdateSolution PUT /solutions/{id} — 整条替换，id 与 createdAt 保留，updatedAt 刷新。
func (s *State) UpdateSolution(w http.ResponseWriter, r *http.Request) {
	id := r.PathValue("id")
	var in Solution
	if err := json.NewDecoder(r.Body).Decode(&in); err != nil {
		WriteError(w, "bad_request", "请求体不是合法 JSON", http.StatusBadRequest)
		return
	}
	sol, apiErr := prepare(in)
	if apiErr != nil {
		writeAPIError(w, apiErr)
		return
	}

	s.mu.Lock()
	old, ok := s.items[id]
	if !ok {
		s.mu.Unlock()
		WriteError(w, "not_found", "方案不存在", http.StatusNotFound)
		return
	}
	sol.ID, sol.CreatedAt = id, old.CreatedAt
	sol.UpdatedAt = nowRFC3339()
	s.items[id] = sol
	if err := s.persistLocked(); err != nil {
		s.items[id] = old
		s.mu.Unlock()
		internalError(w, "保存 solutions 失败", err)
		return
	}
	s.mu.Unlock()

	WriteJSON(w, sol, http.StatusOK)
}

// DeleteSolution DELETE /solutions/{id} — 删除，id 不存在回 404。
func (s *State) DeleteSolution(w http.ResponseWriter, r *http.Request) {
	id := r.PathValue("id")

	s.mu.Lock()
	old, ok := s.items[id]
	if !ok {
		s.mu.Unlock()
		WriteError(w, "not_found", "方案不存在", http.StatusNotFound)
		return
	}
	delete(s.items, id)
	if err := s.persistLocked(); err != nil {
		s.items[id] = old
		s.mu.Unlock()
		internalError(w, "保存 solutions 失败", err)
		return
	}
	s.mu.Unlock()

	WriteJSON(w, map[string]string{"deleted": id}, http.StatusOK)
}

func (s *State) get(id string) (Solution, bool) {
	s.mu.Lock()
	defer s.mu.Unlock()
	sol, ok := s.items[id]
	return sol, ok
}
