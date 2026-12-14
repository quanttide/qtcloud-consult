# API 参考

统一约定：请求体与响应体都是 JSON（响应带 `Content-Type: application/json; charset=utf-8`），错误只有一种形状——

```json
{"error": {"code": "not_found", "message": "方案不存在"}}
```

`code` 给程序分支，`message` 给人看。客户端只按这一种形状解析错误。

## 认证

**读公开，写要认人**：`GET` 不用登录；`POST` / `PUT` / `DELETE` 必须带 `Authorization: Bearer <令牌>`，服务端拿它回查身份云的 `/userinfo`，身份不明一律不写。

身份云地址由 `QTCLOUD_CONSULT_API_BASE_URL` 派生成 `<base>/qtcloud-auth`，不另立一项配置。

鉴权在解析请求体与校验之前：写请求缺凭据或凭据无效时先回 `401` / `502`，不关心请求体是否合法。

## 跨域

浏览器端 lite 与 studio 和服务不同源，所有响应都带：

| 响应头 | 值 |
|---|---|
| `Access-Control-Allow-Origin` | `*` |
| `Access-Control-Allow-Methods` | `GET, POST, PUT, DELETE, OPTIONS` |
| `Access-Control-Allow-Headers` | `Content-Type, Authorization` |

`OPTIONS` 预检直接回 `204`，不进鉴权与业务处理。任意来源放行是因为读公开、写靠 `Authorization` 判身份，不靠 Cookie。

---

## solutions

一条咨询方案，字段直接取标准库 `quanttide-consult-toolkit` 的 Go 包（`Solution`）——本服务不另立字段，lite 与其它语言包读的是同一份口径。

一个文件夹是一份方案，文件夹里的条目是它的子方案：`name` 顶层用目录名，子方案用 `{parent}-{child}`，`parent` 指回父方案。正文是 Markdown，按 需求 → 意图 → 方案 → 验收 四段组织。

### 字段

| 字段 | 类型 | 提交 | 说明 |
|---|---|---|---|
| `id` | string | 可省 | UUID；不提交、空串或纯空白时服务端生成 v4，提交了必须是合法 UUID |
| `name` | string | 必填 | 方案唯一标识 |
| `parent` | string | 可省 | 父方案；子方案的 `name` 必须以 `{parent}-` 开头 |
| `title` | string | 必填 | 方案标题 |
| `description` | string | 可省 | 一句话摘要 |
| `content` | string | 必填 | Markdown 正文 |

服务端对 `id`（有值时）、`name`、`parent`、`title`、`description` 去掉首尾空白；`content` 原样保留。

### 路由

| 方法与路径 | 用途 | 成功 | 失败 |
|---|---|---|---|
| `GET /solutions` | 列表，`?parent=` 精确过滤；按 `name` 排，同名按 `id` 兜底 | `200` + 数组 | `500` |
| `POST /solutions` | 新建；不带 `id` 时服务端生成 UUID v4 | `201` + 单条 | `400` `401` `409` `500` `502` |
| `GET /solutions/{id}` | 单条 | `200` + 单条 | `404` `500` |
| `PUT /solutions/{id}` | 整条替换；`id` 以路径为准，body 里的 `id` 可省，带了与路径不一致回 400 | `200` + 单条 | `400` `401` `404` `500` `502` |
| `DELETE /solutions/{id}` | 删除 | `200` + `{"deleted":"<id>"}` | `401` `404` `500` `502` |

`GET /solutions` 无命中回空数组 `[]`，不回 `null`。`PUT` 是整条替换：未提交的可选字段按空值覆盖，不做局部合并，也不隐式保留旧值。

### 状态码与错误码

| 状态码 | code | 触发条件 |
|---|---|---|
| `400` | `bad_request` | 请求体不是合法 JSON |
| `400` | `invalid_solution` | 标准库 `Solution.Validate` 不通过：`id` 不是 UUID、`title`/`name`/`content` 为空、子方案的 `name` 没带父前缀 |
| `400` | `invalid_id` | PUT 时 body 里的 `id` 与路径不一致 |
| `401` | `authorization_required` | 写操作没带令牌，或令牌无效 |
| `401` | `token_revoked` | 令牌已撤销，需重新创建 |
| `401` | `token_expired` | 令牌已过期，需重新创建 |
| `404` | `not_found` | `{id}` 不存在（GET / PUT / DELETE） |
| `409` | `conflict` | POST 时同 `id` 已存在 |
| `500` | `internal` | 生成 id 失败、落盘失败等服务内部错误；细节只进日志，不出接口 |
| `502` | `auth_upstream_unavailable` | 身份云不可用；身份判定不本地化，不放行 |

写操作先改内存、再整份落盘；落盘失败回滚内存并回 `500`，内存与磁盘不劈叉。写之前先认人，认不过连内存都不碰。

路由表未匹配到路径或方法时，由 Go 的 `ServeMux` 直接回 `404` / `405`，不是上面的错误体；客户端按状态码兜底。

### 示例

```bash
# 新建（id 由服务端生成）
curl -s -X POST localhost:8080/solutions \
  -H 'Content-Type: application/json' \
  -H 'Authorization: Bearer <令牌>' \
  -d '{"name":"devops-engineering","title":"DevOps 工程","description":"从规划到监控的工程全流程规范","content":"## 需求\n\n发布总出事。"}'
# 201 → {"id":"857b440a-…","name":"devops-engineering", …}

# 按父方案列子方案
curl -s 'localhost:8080/solutions?parent=devops-engineering'

# 整条替换
curl -s -X PUT localhost:8080/solutions/<id> \
  -H 'Content-Type: application/json' \
  -H 'Authorization: Bearer <令牌>' \
  -d '{"name":"devops-engineering","title":"DevOps 工程（改）","description":"改后的摘要","content":"## 方案\n\n改了一版"}'

# 删除
curl -s -X DELETE localhost:8080/solutions/<id> \
  -H 'Authorization: Bearer <令牌>'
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
| `GET /version` | 版本号 | `200` + `{"version":"0.1.0-beta.1"}` |

版本号出自 `src/provider/internal/version`，与 CHANGELOG 条目、tag `provider/v*` 三者一致；当前值为 `0.1.0-beta.1`。
