package api

import (
	"bytes"
	"encoding/json"
	"errors"
	"io"
	"log/slog"
	"net/http"
	"sort"
	"strings"

	"github.com/quanttide/quanttide-auth-toolkit/packages/go/pkg/identity"
)

// maxBodyBytes 是请求体上限：超过回 413，避免无界读入。
const maxBodyBytes = 1 << 20

// decodeJSON 读一个完整 JSON 对象：未知字段忽略；空体、类型错、非对象根、
// 多个根值或尾随内容都归 bad_request，超过上限归 payload_too_large。
func decodeJSON[T any](w http.ResponseWriter, r *http.Request) (T, *Error) {
	var in T
	body, err := io.ReadAll(http.MaxBytesReader(w, r.Body, maxBodyBytes))
	if err != nil {
		var tooLarge *http.MaxBytesError
		if errors.As(err, &tooLarge) {
			return in, &Error{Status: http.StatusRequestEntityTooLarge, Code: "payload_too_large", Message: "请求体过大"}
		}
		return in, &Error{Status: http.StatusBadRequest, Code: "bad_request", Message: "请求体不是合法 JSON"}
	}
	trimmed := bytes.TrimSpace(body)
	if len(trimmed) == 0 || trimmed[0] != '{' {
		return in, &Error{Status: http.StatusBadRequest, Code: "bad_request", Message: "请求体必须是 JSON 对象"}
	}
	dec := json.NewDecoder(bytes.NewReader(trimmed))
	if err := dec.Decode(&in); err != nil {
		return in, &Error{Status: http.StatusBadRequest, Code: "bad_request", Message: "请求体不是合法 JSON"}
	}
	if err := dec.Decode(&struct{}{}); !errors.Is(err, io.EOF) {
		return in, &Error{Status: http.StatusBadRequest, Code: "bad_request", Message: "请求体只能包含一个 JSON 对象"}
	}
	return in, nil
}

// decodeSolution 读一个方案对象。
func decodeSolution(w http.ResponseWriter, r *http.Request) (Solution, *Error) {
	return decodeJSON[Solution](w, r)
}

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

// writeAuthError 是写操作对外的失败口径：状态码、错误码、文案与挑战头都归 toolkit，
// 本服务只补一条上游故障日志——对外的 502 不带内部细节，没有日志就查不出原因。
func writeAuthError(w http.ResponseWriter, err error) {
	if !errors.Is(err, identity.ErrTokenRevoked) &&
		!errors.Is(err, identity.ErrTokenExpired) &&
		!errors.Is(err, identity.ErrUnauthorized) {
		slog.Warn("auth upstream unavailable", "error", err)
	}
	identity.WriteHTTPError(w, err)
}

// requireUser 写操作的闸：以身份云为准，回查 /userinfo；身份不明一律不写。
// 需要记归属的写操作（咨询）拿返回的账号补 owner 与反馈作者。
func (s *State) requireUser(w http.ResponseWriter, r *http.Request) (identity.User, bool) {
	user, err := s.auth.UserInfo(r.Context(), r.Header.Get("Authorization"))
	if err != nil {
		writeAuthError(w, err)
		return identity.User{}, false
	}
	return user, true
}

// requireIdentity 只要「有身份」不要账号信息的写操作走这里。
func (s *State) requireIdentity(w http.ResponseWriter, r *http.Request) bool {
	_, ok := s.requireUser(w, r)
	return ok
}

// identityName 取账号可读名：用户名 → 邮箱 → sub，都空返回空串。
func identityName(user identity.User) string {
	for _, value := range []string{user.Username, user.Email, user.Sub} {
		if trimmed := strings.TrimSpace(value); trimmed != "" {
			return trimmed
		}
	}
	return ""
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
	if !s.requireIdentity(w, r) {
		return
	}
	in, apiErr := decodeSolution(w, r)
	if apiErr != nil {
		writeAPIError(w, apiErr)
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
	if err := s.persistSolutionsLocked(); err != nil {
		delete(s.items, sol.ID)
		s.mu.Unlock()
		internalError(w, "保存 solutions 失败", err)
		return
	}
	s.mu.Unlock()

	w.Header().Set("ETag", solutionETag(sol))
	WriteJSON(w, sol, http.StatusCreated)
}

// GetSolution GET /solutions/{id} — 单条，id 不存在回 404；响应带 ETag 供条件更新。
func (s *State) GetSolution(w http.ResponseWriter, r *http.Request) {
	sol, ok := s.get(r.PathValue("id"))
	if !ok {
		WriteError(w, "not_found", "方案不存在", http.StatusNotFound)
		return
	}
	w.Header().Set("ETag", solutionETag(sol))
	WriteJSON(w, sol, http.StatusOK)
}

// UpdateSolution PUT /solutions/{id} — 整条替换，id 以路径为准。
func (s *State) UpdateSolution(w http.ResponseWriter, r *http.Request) {
	if !s.requireIdentity(w, r) {
		return
	}
	id := r.PathValue("id")
	in, apiErr := decodeSolution(w, r)
	if apiErr != nil {
		writeAPIError(w, apiErr)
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
	// 条件更新：带了 If-Match 就必须对上当前 ETag，否则说明别人先改过，
	// 回 412 不静默覆盖。不带 If-Match 的老客户端照旧整条替换。
	if ifMatch := r.Header.Get("If-Match"); ifMatch != "" && ifMatch != solutionETag(old) {
		s.mu.Unlock()
		WriteError(w, "precondition_failed", "方案已被其他人修改", http.StatusPreconditionFailed)
		return
	}
	s.items[id] = sol
	if err := s.persistSolutionsLocked(); err != nil {
		s.items[id] = old
		s.mu.Unlock()
		internalError(w, "保存 solutions 失败", err)
		return
	}
	s.mu.Unlock()

	w.Header().Set("ETag", solutionETag(sol))
	WriteJSON(w, sol, http.StatusOK)
}

// DeleteSolution DELETE /solutions/{id} — 删除，id 不存在回 404。
func (s *State) DeleteSolution(w http.ResponseWriter, r *http.Request) {
	if !s.requireIdentity(w, r) {
		return
	}
	id := r.PathValue("id")

	s.mu.Lock()
	old, ok := s.items[id]
	if !ok {
		s.mu.Unlock()
		WriteError(w, "not_found", "方案不存在", http.StatusNotFound)
		return
	}
	delete(s.items, id)
	if err := s.persistSolutionsLocked(); err != nil {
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
