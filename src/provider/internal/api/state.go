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

// State 是运行态：内存索引 + 落盘存储。写操作先改内存、再整份落盘，
// 落盘失败回滚内存，内存与磁盘不劈叉。
type State struct {
	st    store.Store
	auth  *identity.Client
	mu    sync.Mutex
	items map[string]Solution
}

// NewState 启动时把整份数据读进内存。读失败直接报错让进程起不来——
// 对象存储会失联，「读不到」不能伪装成「0 条」。
func NewState(st store.Store, auth *identity.Client) (*State, error) {
	s := &State{st: st, auth: auth, items: map[string]Solution{}}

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
		if err := sol.Validate(); err != nil {
			return nil, fmt.Errorf("解析 solutions 失败：%s 不合法（%w）", sol.ID, err)
		}
		s.items[sol.ID] = sol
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
