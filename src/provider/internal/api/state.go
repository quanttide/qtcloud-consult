package api

import (
	"crypto/rand"
	"encoding/json"
	"fmt"
	"io"
	"sort"
	"sync"

	"github.com/quanttide/quanttide-auth-toolkit/packages/go/pkg/identity"
	consult "github.com/quanttide/quanttide-consult-toolkit/packages/go/pkg"

	"github.com/quanttide/qtcloud-consult-provider/internal/store"
)

// Solution 一条咨询方案，直接取标准库的模型：id / name / parent / title / description / content。
//
// 本服务不另立字段——领域模型只活在一处（quanttide-consult-toolkit 的 Go 包），
// lite 与其它语言包读的是同一份口径。id 是 UUID；客户端不提交时由服务端生成。
type Solution = consult.Solution

// idRand 是 id 的随机源，测试注入桩源，判据不依赖真随机。
var idRand io.Reader = cryptoRandReader{}

type cryptoRandReader struct{}

func (cryptoRandReader) Read(p []byte) (int, error) { return rand.Read(p) }

// State 是运行态：两套资源各自的内存索引 + 落盘存储。
// 写操作先改内存、再整份落盘，落盘失败回滚内存，内存与磁盘不劈叉。
type State struct {
	st            store.Store
	consultStore  store.Store
	auth          *identity.Client
	mu            sync.Mutex
	items         map[string]Solution
	consultations map[string]Consultation
}

// NewState 只装方案清单；咨询清单留空、不落盘，给只看 solutions 的测试用。
func NewState(st store.Store, auth *identity.Client) (*State, error) {
	return NewStateWithConsultations(st, nil, auth)
}

// NewStateWithConsultations 启动时把两份数据都读进内存。读失败直接报错让进程起不来——
// 对象存储会失联，「读不到」不能伪装成「0 条」。
func NewStateWithConsultations(st, consultStore store.Store, auth *identity.Client) (*State, error) {
	s := &State{
		st:            st,
		consultStore:  consultStore,
		auth:          auth,
		items:         map[string]Solution{},
		consultations: map[string]Consultation{},
	}
	if err := s.loadSolutions(); err != nil {
		return nil, err
	}
	if err := s.loadConsultations(); err != nil {
		return nil, err
	}
	return s, nil
}

func (s *State) loadSolutions() error {
	data, found, err := s.st.Load()
	if err != nil {
		return fmt.Errorf("加载 solutions 失败：%w", err)
	}
	if !found || len(data) == 0 {
		return nil
	}
	var list []Solution
	if err := json.Unmarshal(data, &list); err != nil {
		return fmt.Errorf("解析 solutions 失败：%w", err)
	}
	for _, sol := range list {
		if err := sol.Validate(); err != nil {
			return fmt.Errorf("解析 solutions 失败：%s 不合法（%w）", sol.ID, err)
		}
		s.items[sol.ID] = sol
	}
	return nil
}

func (s *State) loadConsultations() error {
	if s.consultStore == nil {
		return nil
	}
	data, found, err := s.consultStore.Load()
	if err != nil {
		return fmt.Errorf("加载 consultations 失败：%w", err)
	}
	if !found || len(data) == 0 {
		return nil
	}
	var list []Consultation
	if err := json.Unmarshal(data, &list); err != nil {
		return fmt.Errorf("解析 consultations 失败：%w", err)
	}
	for _, item := range list {
		if err := item.Validate(); err != nil {
			return fmt.Errorf("解析 consultations 失败：%s 不合法（%w）", item.ID, err)
		}
		if item.Checks == nil {
			item.Checks = []bool{}
		}
		if item.Steps == nil {
			item.Steps = []string{}
		}
		s.consultations[item.ID] = item
	}
	return nil
}

// persistSolutionsLocked 整份落盘，调用方持锁。
func (s *State) persistSolutionsLocked() error {
	list := make([]Solution, 0, len(s.items))
	for _, sol := range s.items {
		list = append(list, sol)
	}
	// 落盘按 id 排序，同一份数据只有一种字节形态，diff 才有意义。
	sort.Slice(list, func(i, j int) bool { return list[i].ID < list[j].ID })
	raw, err := json.MarshalIndent(list, "", "  ")
	if err != nil {
		return fmt.Errorf("序列化 solutions 失败：%w", err)
	}
	return s.st.Save(raw)
}

// persistConsultationsLocked 整份落盘，调用方持锁；没有咨询存储时跳过。
func (s *State) persistConsultationsLocked() error {
	if s.consultStore == nil {
		return nil
	}
	list := make([]Consultation, 0, len(s.consultations))
	for _, item := range s.consultations {
		list = append(list, item)
	}
	sort.Slice(list, func(i, j int) bool { return list[i].ID < list[j].ID })
	raw, err := json.MarshalIndent(list, "", "  ")
	if err != nil {
		return fmt.Errorf("序列化 consultations 失败：%w", err)
	}
	if err := s.consultStore.Save(raw); err != nil {
		return err
	}
	return nil
}

// newID 生成 UUID v4：标准库要求 id 是 UUID，版本位与变体位按规范置位。
func newID() (string, error) {
	var b [16]byte
	if _, err := io.ReadFull(idRand, b[:]); err != nil {
		return "", fmt.Errorf("生成 id 失败：%w", err)
	}
	b[6] = b[6]&0x0f | 0x40 // 版本 4
	b[8] = b[8]&0x3f | 0x80 // RFC 4122 变体
	return fmt.Sprintf("%x-%x-%x-%x-%x", b[0:4], b[4:6], b[6:8], b[8:10], b[10:16]), nil
}

// isZeroID 判断客户端有没有自带 id。
func isZeroID(id string) bool { return id == "" }

// isUUID 判断是不是 36 位带连字符的 UUID（大小写十六进制都收）。
func isUUID(s string) bool {
	if len(s) != 36 {
		return false
	}
	for i, ch := range s {
		switch i {
		case 8, 13, 18, 23:
			if ch != '-' {
				return false
			}
		default:
			if !((ch >= '0' && ch <= '9') || (ch >= 'a' && ch <= 'f') || (ch >= 'A' && ch <= 'F')) {
				return false
			}
		}
	}
	return true
}
