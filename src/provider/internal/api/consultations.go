package api

import (
	"fmt"
	"net/http"
	"sort"
	"strconv"
	"strings"
)

// ConsultationStatus 咨询单的四个阶段，与咨询试点原型的四态一致。
type ConsultationStatus string

// 咨询单的状态取值。
const (
	ConsultationPending    ConsultationStatus = "pending"     // 待响应
	ConsultationInProgress ConsultationStatus = "in_progress" // 实施中
	ConsultationVerifying  ConsultationStatus = "verifying"   // 待验证
	ConsultationResolved   ConsultationStatus = "resolved"    // 已解决
)

// ConsultationFeedback 一次实施反馈：问题解决到什么程度、有什么证据。
type ConsultationFeedback struct {
	Result string `json:"result"` // resolved / partial / unresolved
	Note   string `json:"note"`
	Proof  string `json:"proof"`
	Author string `json:"author,omitempty"` // 反馈人身份名，服务端按调用方回填
}

// Consultation 一条咨询单：问题本身 + 实施状态 + 交付与反馈。
//
// 咨询页看问题与状态，实施页看关联方案、逐步勾选、交付物与反馈，
// 两者是同一条记录的不同投影，不拆成两张表。
type Consultation struct {
	ID         string                 `json:"id"`
	Question   string                 `json:"question"`
	Hope       string                 `json:"hope"`
	Background string                 `json:"background"`
	Status     ConsultationStatus     `json:"status"`
	Solution   string                 `json:"solution"` // 关联方案的 name，可空
	Owner      string                 `json:"owner"`
	Urgent     bool                   `json:"urgent"`
	Reply      string                 `json:"reply"`
	Checks     []bool                 `json:"checks"`
	Steps      []string               `json:"steps"`
	Delivery   string                 `json:"delivery"`
	Feedback   []ConsultationFeedback `json:"feedback"`
}

// Validate 校验咨询单：id 是 UUID、问题与期望非空、状态在四态之内。
func (c Consultation) Validate() error {
	if !isUUID(c.ID) {
		return fmt.Errorf("id 不是合法 UUID")
	}
	if strings.TrimSpace(c.Question) == "" {
		return fmt.Errorf("question 不能为空")
	}
	if strings.TrimSpace(c.Hope) == "" {
		return fmt.Errorf("hope 不能为空")
	}
	switch c.Status {
	case ConsultationPending, ConsultationInProgress, ConsultationVerifying, ConsultationResolved:
		return nil
	default:
		return fmt.Errorf("未知的状态：%s", c.Status)
	}
}

// decodeConsultation 读一个完整 JSON 对象，规则与 solutions 一致。
func decodeConsultation(w http.ResponseWriter, r *http.Request) (Consultation, *Error) {
	return decodeJSON[Consultation](w, r)
}

// prepareConsultation 校验并规整客户端提交的字段：去空白，空 id 由调用方补，
// 空状态按「待响应」。
func prepareConsultation(in Consultation) (Consultation, *Error) {
	out := Consultation{
		ID:         strings.TrimSpace(in.ID),
		Question:   strings.TrimSpace(in.Question),
		Hope:       strings.TrimSpace(in.Hope),
		Background: strings.TrimSpace(in.Background),
		Status:     ConsultationStatus(strings.TrimSpace(string(in.Status))),
		Solution:   strings.TrimSpace(in.Solution),
		Owner:      strings.TrimSpace(in.Owner),
		Urgent:     in.Urgent,
		Reply:      strings.TrimSpace(in.Reply),
		Delivery:   strings.TrimSpace(in.Delivery),
		Checks:     in.Checks,
		Steps:      cleanSteps(in.Steps),
		Feedback:   make([]ConsultationFeedback, 0, len(in.Feedback)),
	}
	if out.Status == "" {
		out.Status = ConsultationPending
	}
	if out.Checks == nil {
		out.Checks = []bool{}
	}
	for _, f := range in.Feedback {
		out.Feedback = append(out.Feedback, ConsultationFeedback{
			Result: strings.TrimSpace(f.Result),
			Note:   strings.TrimSpace(f.Note),
			Proof:  strings.TrimSpace(f.Proof),
			Author: strings.TrimSpace(f.Author),
		})
	}

	if out.ID == "" {
		if err := validateConsultationWithoutID(out); err != nil {
			return out, &Error{Status: http.StatusBadRequest, Code: "invalid_consultation", Message: err.Error()}
		}
		return out, nil
	}
	if err := out.Validate(); err != nil {
		return out, &Error{Status: http.StatusBadRequest, Code: "invalid_consultation", Message: err.Error()}
	}
	return out, nil
}

// validateConsultationWithoutID 校验除 id 以外的字段：临时补一个合法 UUID 再走同一套规则。
func validateConsultationWithoutID(c Consultation) error {
	c.ID = "00000000-0000-4000-8000-000000000000"
	return c.Validate()
}

// cleanSteps 去掉步骤首尾空白并丢弃空行；nil 保留为 nil，供更新时判断旧客户端未传 steps。
func cleanSteps(steps []string) []string {
	if steps == nil {
		return nil
	}
	out := make([]string, 0, len(steps))
	for _, step := range steps {
		if trimmed := strings.TrimSpace(step); trimmed != "" {
			out = append(out, trimmed)
		}
	}
	return out
}

func consultationRank(status ConsultationStatus) int {
	switch status {
	case ConsultationPending:
		return 0
	case ConsultationInProgress:
		return 1
	case ConsultationVerifying:
		return 2
	case ConsultationResolved:
		return 3
	default:
		return 4
	}
}

// stampFeedbackAuthor 给没写作者的反馈补上调用方身份：谁做的反馈由服务端记，不靠客户端自填。
func stampFeedbackAuthor(c *Consultation, name string) {
	if name == "" {
		return
	}
	for i := range c.Feedback {
		if c.Feedback[i].Author == "" {
			c.Feedback[i].Author = name
		}
	}
}

// ListConsultations GET /consultations?status=&solution=&owner=&urgent= — 列咨询单，按状态、关联方案、提问人与紧急过滤。
func (s *State) ListConsultations(w http.ResponseWriter, r *http.Request) {
	query := r.URL.Query()
	status := query.Get("status")
	solution := query.Get("solution")
	owner := query.Get("owner")
	var urgent *bool
	if raw := query.Get("urgent"); raw != "" {
		value, err := strconv.ParseBool(raw)
		if err != nil {
			WriteError(w, "invalid_query", "urgent 只能是 true 或 false", http.StatusBadRequest)
			return
		}
		urgent = &value
	}

	s.mu.Lock()
	out := make([]Consultation, 0, len(s.consultations))
	for _, item := range s.consultations {
		if status != "" && string(item.Status) != status {
			continue
		}
		if solution != "" && item.Solution != solution {
			continue
		}
		if owner != "" && item.Owner != owner {
			continue
		}
		if urgent != nil && item.Urgent != *urgent {
			continue
		}
		out = append(out, item)
	}
	s.mu.Unlock()

	// 待响应在前，同状态按 id 兜底，顺序稳定。
	sort.Slice(out, func(i, j int) bool {
		ri, rj := consultationRank(out[i].Status), consultationRank(out[j].Status)
		if ri != rj {
			return ri < rj
		}
		return out[i].ID < out[j].ID
	})
	WriteJSON(w, out, http.StatusOK)
}

// CreateConsultation POST /consultations — 新建；id 没给就服务端生成 UUID，提问人没给就按调用方身份补。
func (s *State) CreateConsultation(w http.ResponseWriter, r *http.Request) {
	user, ok := s.requireUser(w, r)
	if !ok {
		return
	}
	in, apiErr := decodeConsultation(w, r)
	if apiErr != nil {
		writeAPIError(w, apiErr)
		return
	}
	item, apiErr := prepareConsultation(in)
	if apiErr != nil {
		writeAPIError(w, apiErr)
		return
	}
	if item.Steps == nil {
		item.Steps = []string{}
	}
	caller := identityName(user)
	if item.Owner == "" {
		item.Owner = caller
	}
	stampFeedbackAuthor(&item, caller)
	if item.Solution != "" && !s.solutionNameExists(item.Solution) {
		WriteError(w, "invalid_consultation", "关联的方案不存在", http.StatusBadRequest)
		return
	}
	if item.ID == "" {
		id, err := newID()
		if err != nil {
			internalError(w, "生成 id 失败", err)
			return
		}
		item.ID = id
	}

	s.mu.Lock()
	if _, exists := s.consultations[item.ID]; exists {
		s.mu.Unlock()
		WriteError(w, "conflict", "同 id 的咨询已存在", http.StatusConflict)
		return
	}
	s.consultations[item.ID] = item
	if err := s.persistConsultationsLocked(); err != nil {
		delete(s.consultations, item.ID)
		s.mu.Unlock()
		internalError(w, "保存 consultations 失败", err)
		return
	}
	s.mu.Unlock()

	w.Header().Set("ETag", consultationETag(item))
	WriteJSON(w, item, http.StatusCreated)
}

// GetConsultation GET /consultations/{id} — 单条，不存在回 404；响应带 ETag。
func (s *State) GetConsultation(w http.ResponseWriter, r *http.Request) {
	item, ok := s.getConsultation(r.PathValue("id"))
	if !ok {
		WriteError(w, "not_found", "咨询不存在", http.StatusNotFound)
		return
	}
	w.Header().Set("ETag", consultationETag(item))
	WriteJSON(w, item, http.StatusOK)
}

// UpdateConsultation PUT /consultations/{id} — 整条替换，id 以路径为准；新反馈的作者按调用方回填。
func (s *State) UpdateConsultation(w http.ResponseWriter, r *http.Request) {
	user, ok := s.requireUser(w, r)
	if !ok {
		return
	}
	id := r.PathValue("id")
	in, apiErr := decodeConsultation(w, r)
	if apiErr != nil {
		writeAPIError(w, apiErr)
		return
	}
	item, apiErr := prepareConsultation(in)
	if apiErr != nil {
		writeAPIError(w, apiErr)
		return
	}
	stampFeedbackAuthor(&item, identityName(user))
	if item.ID != "" && item.ID != id {
		WriteError(w, "invalid_id", "路径里的 id 与请求体里的 id 不一致", http.StatusBadRequest)
		return
	}
	item.ID = id
	if item.Solution != "" && !s.solutionNameExists(item.Solution) {
		WriteError(w, "invalid_consultation", "关联的方案不存在", http.StatusBadRequest)
		return
	}

	s.mu.Lock()
	old, ok := s.consultations[id]
	if !ok {
		s.mu.Unlock()
		WriteError(w, "not_found", "咨询不存在", http.StatusNotFound)
		return
	}
	// 旧客户端（不认识 steps 的版本）整条替换时不传 steps：沿用旧步骤，不把实施清单清空。
	if item.Steps == nil {
		item.Steps = old.Steps
	}
	if ifMatch := r.Header.Get("If-Match"); ifMatch != "" && ifMatch != consultationETag(old) {
		s.mu.Unlock()
		WriteError(w, "precondition_failed", "咨询已被其他人修改", http.StatusPreconditionFailed)
		return
	}
	s.consultations[id] = item
	if err := s.persistConsultationsLocked(); err != nil {
		s.consultations[id] = old
		s.mu.Unlock()
		internalError(w, "保存 consultations 失败", err)
		return
	}
	s.mu.Unlock()

	w.Header().Set("ETag", consultationETag(item))
	WriteJSON(w, item, http.StatusOK)
}

// DeleteConsultation DELETE /consultations/{id} — 删除，不存在回 404。
func (s *State) DeleteConsultation(w http.ResponseWriter, r *http.Request) {
	if !s.requireIdentity(w, r) {
		return
	}
	id := r.PathValue("id")

	s.mu.Lock()
	old, ok := s.consultations[id]
	if !ok {
		s.mu.Unlock()
		WriteError(w, "not_found", "咨询不存在", http.StatusNotFound)
		return
	}
	delete(s.consultations, id)
	if err := s.persistConsultationsLocked(); err != nil {
		s.consultations[id] = old
		s.mu.Unlock()
		internalError(w, "保存 consultations 失败", err)
		return
	}
	s.mu.Unlock()

	WriteJSON(w, map[string]string{"deleted": id}, http.StatusOK)
}

func (s *State) getConsultation(id string) (Consultation, bool) {
	s.mu.Lock()
	defer s.mu.Unlock()
	item, ok := s.consultations[id]
	return item, ok
}

// solutionNameExists 判断关联方案的 name 是否存在；接受调用方未持锁。
func (s *State) solutionNameExists(name string) bool {
	s.mu.Lock()
	defer s.mu.Unlock()
	for _, sol := range s.items {
		if sol.Name == name {
			return true
		}
	}
	return false
}
