package api

import (
	"crypto/rand"
	"encoding/hex"
	"encoding/json"
	"errors"
	"fmt"
	"io"
	"sort"
	"sync"
	"time"

	"github.com/quanttide/qtcloud-consult-provider/internal/store"
)

// Solution 一条解决方案：方向 → 方案 → 步骤，与 lite 清单同一份口径。
//
// id、createdAt、updatedAt 由服务端生成（RFC3339），客户端提交的这三项不作数。
type Solution struct {
	ID          string   `json:"id"`
	Name        string   `json:"name"`
	Direction   string   `json:"direction"`
	Status      string   `json:"status"` // wip（研发中）| draft（待分解）
	Summary     string   `json:"summary"`
	Steps       []string `json:"steps"`
	Source      string   `json:"source,omitempty"`      // 方法本体的事实源入口
	SourceLabel string   `json:"sourceLabel,omitempty"` // 事实源的人话标签
	CreatedAt   string   `json:"createdAt"`
	UpdatedAt   string   `json:"updatedAt"`
}

// idRand 是 id 的随机源，测试注入桩源，判据不依赖真随机。
var idRand io.Reader = cryptoRandReader{}

type cryptoRandReader struct{}

func (cryptoRandReader) Read(p []byte) (int, error) { return rand.Read(p) }

// State 是运行态：内存索引 + 落盘存储。写操作先改内存、再整份落盘，
// 落盘失败回滚内存，内存与磁盘不劈叉。
type State struct {
	st    store.Store
	mu    sync.Mutex
	items map[string]Solution
}

// NewState 启动时把整份数据读进内存。读失败直接报错让进程起不来——
// 对象存储会失联，「读不到」不能伪装成「0 条」。
func NewState(st store.Store) (*State, error) {
	s := &State{st: st, items: map[string]Solution{}}

	data, found, err := st.Load()
	if err != nil {
		return nil, fmt.Errorf("加载 solutions 失败：%w", err)
	}
	if !found || len(data) == 0 {
		return s, nil
	}
	var list []Solution
	if err := json.Unmarshal(data, &list); err != nil {
		return nil, fmt.Errorf("解析 solutions 失败：%w", err)
	}
	for _, sol := range list {
		if sol.ID == "" {
			return nil, errors.New("解析 solutions 失败：有记录缺 id")
		}
		s.items[sol.ID] = normalize(sol)
	}
	return s, nil
}

// persistLocked 整份落盘，调用方持锁。
func (s *State) persistLocked() error {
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

// normalize 补齐可选字段的空形态，读写两侧一致。
func normalize(sol Solution) Solution {
	if sol.Steps == nil {
		sol.Steps = []string{}
	}
	return sol
}

// newID 生成新 id：16 位 hex。
func newID() (string, error) {
	var b [8]byte
	if _, err := io.ReadFull(idRand, b[:]); err != nil {
		return "", fmt.Errorf("生成 id 失败：%w", err)
	}
	return hex.EncodeToString(b[:]), nil
}

// nowRFC3339 服务端时间戳（UTC）。
func nowRFC3339() string {
	return time.Now().UTC().Format(time.RFC3339)
}
