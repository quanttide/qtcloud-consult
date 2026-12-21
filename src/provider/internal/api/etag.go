package api

import (
	"crypto/sha256"
	"encoding/hex"
	"encoding/json"
)

// contentETag 对任一资源的规范化 JSON 取 SHA-256：同样内容永远同一个值，改一个字就变。
//
// 条件更新走 HTTP 的 ETag / If-Match，不往领域模型里加版本字段。
func contentETag(v any) string {
	raw, err := json.Marshal(v)
	if err != nil {
		return ""
	}
	sum := sha256.Sum256(raw)
	return `"` + hex.EncodeToString(sum[:]) + `"`
}

// solutionETag 是方案当前内容的强版本标识。
func solutionETag(sol Solution) string { return contentETag(sol) }

// consultationETag 是咨询单当前内容的强版本标识。
func consultationETag(c Consultation) string { return contentETag(c) }
