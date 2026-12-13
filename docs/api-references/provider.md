# API 参考

统一约定：请求与响应都是 JSON（`Content-Type: application/json; charset=utf-8`），错误只有一种形状——

```json
{"error": {"code": "not_found", "message": "方案不存在"}}
```

`code` 给程序分支，`message` 给人看。客户端只按这一种形状解析错误。

---

## solutions

解决方案清单的一条记录：方向 → 方案 → 步骤，与 lite 清单同一份口径。

### 字段

| 字段 | 类型 | 读写 | 说明 |
|---|---|---|---|
| `id` | string | 服务端 | 16 位 hex，客户端提交不作数 |
| `name` | string | 客户端 | 必填，trim 后非空 |
| `direction` | string | 客户端 | 方向，如 `工程交付` |
| `status` | string | 客户端 | `wip`（研发中）\| `draft`（待分解）；缺省补 `wip` |
| `summary` | string | 客户端 | 摘要 |
| `steps` | string[] | 客户端 | 步骤；缺省补 `[]` |
| `source` | string | 客户端 | 方法本体的事实源入口，可省 |
| `sourceLabel` | string | 客户端 | 事实源的人话标签，可省 |
| `createdAt` | string | 服务端 | RFC3339 UTC，客户端提交不作数 |
| `updatedAt` | string | 服务端 | RFC3339 UTC，PUT 时刷新 |

### 路由

| 方法与路径 | 用途 | 成功 | 失败 |
|---|---|---|---|
| `GET /solutions` | 列表，`?direction=` 精确过滤；新的在前，同一时刻按 id 兜底 | `200` + 数组 | `500` |
| `POST /solutions` | 新建；`id`/`createdAt`/`updatedAt` 服务端生成 | `201` + 单条 | `400` `500` |
| `GET /solutions/{id}` | 单条 | `200` + 单条 | `404` `500` |
| `PUT /solutions/{id}` | 整条替换；保留 `id` 与 `createdAt`，刷新 `updatedAt` | `200` + 单条 | `400` `404` `500` |
| `DELETE /solutions/{id}` | 删除 | `200` + `{"deleted":"<id>"}` | `404` `500` |

### 状态码与错误码

| 状态码 | code | 触发条件 |
|---|---|---|
| `400` | `bad_request` | 请求体不是合法 JSON |
| `400` | `invalid_name` | `name` trim 后为空 |
| `400` | `invalid_status` | `status` 不是 `wip` / `draft` |
| `404` | `not_found` | `{id}` 不存在（GET / PUT / DELETE） |
| `500` | `internal` | 生成 id 失败、落盘失败等服务内部错误；细节只进日志，不出接口 |

写操作先改内存、再整份落盘；落盘失败回滚内存并回 `500`，内存与磁盘不劈叉。

### 示例

```bash
# 新建
curl -s -X POST localhost:8080/solutions \
  -H 'Content-Type: application/json' \
  -d '{"name":"示例方案","direction":"工程交付","status":"wip","steps":["第一步"]}'
# 201 → {"id":"…","createdAt":"…","updatedAt":"…", …}

# 按方向列
curl -s 'localhost:8080/solutions?direction=工程交付'

# 整条替换
curl -s -X PUT localhost:8080/solutions/<id> \
  -H 'Content-Type: application/json' \
  -d '{"name":"示例方案（改）","direction":"工程交付","status":"draft","steps":[]}'

# 删除
curl -s -X DELETE localhost:8080/solutions/<id>
# 200 → {"deleted":"<id>"}
```

---

## healthz

| 方法与路径 | 用途 | 成功 |
|---|---|---|
| `GET /healthz` | 存活检查 | `200` + `{"status":"ok"}` |

无查询参数，无失败分支。

## version

| 方法与路径 | 用途 | 成功 |
|---|---|---|
| `GET /version` | 版本号 | `200` + `{"version":"0.1.0-alpha.1"}` |

版本号出自 `src/provider/internal/version`，与 CHANGELOG 条目、tag `provider/v*` 三者一致。
