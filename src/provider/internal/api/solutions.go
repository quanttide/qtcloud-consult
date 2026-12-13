package api

import (
	"encoding/json"
	"log/slog"
	"net/http"
	"sort"
	"strings"
)

// prepare 校验并规整客户端提交的字段：去空白，空 id 由调用方补。
//
// 校验规则不在这里另写一份——标准库的 Validate 就是判据（id 是 UUID、
// name/title/content 必填、子方案的 name 以 parent + "-" 开头）。
func prepare(in Solution) (Solution, *Error) {
	var out Solution

	out.ID = strings.TrimSpace(in.ID)
	out.Name = strings.TrimSpace(in.Name)
	out.Parent = strings.TrimSpace(in.Parent)
	out.Title = strings.TrimSpace(in.Title)
	out.Description = strings.TrimSpace(in.Description)
	out.Content = in.Content

	if isZeroID(out.ID) {
		out.ID = ""
		// 缺 id 时先跳过 id 校验：服务端马上补一个 UUID。
		if err := validateWithoutID(out); err != nil {
			return out, &Error{Status: http.StatusBadRequest, Code: "invalid_solution", Message: err.Error()}
		}
		return out, nil
	}
	if err := out.Validate(); err != nil {
		return out, &Error{Status: http.StatusBadRequest, Code: "invalid_solution", Message: err.Error()}
	}
	return out, nil
}

// validateWithoutID 校验除 id 以外的字段：把 id 临时补成合法 UUID 再走同一套规则。
func validateWithoutID(sol Solution) error {
	sol.ID = "00000000-0000-4000-8000-000000000000"
	return sol.Validate()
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

// ListSolutions GET /solutions?parent= — 列方案，parent 精确过滤。
func (s *State) ListSolutions(w http.ResponseWriter, r *http.Request) {
	parent := r.URL.Query().Get("parent")

	s.mu.Lock()
	out := make([]Solution, 0, len(s.items))
	for _, sol := range s.items {
		if parent != "" && sol.Parent != parent {
			continue
		}
		out = append(out, sol)
	}
	s.mu.Unlock()

	// 按方案名排：同一父方案的子方案连着出现；同名的按 id 兜底，顺序稳定。
	sort.Slice(out, func(i, j int) bool {
		if out[i].Name != out[j].Name {
			return out[i].Name < out[j].Name
		}
		return out[i].ID < out[j].ID
	})
	WriteJSON(w, out, http.StatusOK)
}

// CreateSolution POST /solutions — 新建；id 没给就服务端生成 UUID。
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
	if sol.ID == "" {
		id, err := newID()
		if err != nil {
			internalError(w, "生成 id 失败", err)
			return
		}
		sol.ID = id
	}

	s.mu.Lock()
	if _, exists := s.items[sol.ID]; exists {
		s.mu.Unlock()
		WriteError(w, "conflict", "同 id 的方案已存在", http.StatusConflict)
		return
	}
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

// UpdateSolution PUT /solutions/{id} — 整条替换，id 以路径为准。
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
	// 路径是 id 的唯一来源：body 里的 id 与路径不一致时以路径为准。
	if sol.ID != "" && sol.ID != id {
		WriteError(w, "invalid_id", "路径里的 id 与请求体里的 id 不一致", http.StatusBadRequest)
		return
	}
	sol.ID = id

	s.mu.Lock()
	old, ok := s.items[id]
	if !ok {
		s.mu.Unlock()
		WriteError(w, "not_found", "方案不存在", http.StatusNotFound)
		return
	}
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
