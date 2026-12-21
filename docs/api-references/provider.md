# API 参考

统一约定：请求体与响应体都是 JSON（响应带 `Content-Type: application/json; charset=utf-8`），错误只有一种形状——

```json
{"error": {"code": "not_found", "message": "方案不存在"}}
```

`code` 给程序分支，`message` 给人看。客户端只按这一种形状解析错误。

所有 API 响应带 `Cache-Control: no-store`，不做 HTTP 缓存。

## 认证

**读公开，写要认人**：`GET` 不用登录；`POST` / `PUT` / `DELETE` 必须带 `Authorization: Bearer <令牌>`，服务端拿它回查身份云的 `/userinfo`，身份不明一律不写。

身份云地址由 `QTCLOUD_CONSULT_API_BASE_URL` 派生成 `<base>/qtcloud-auth`，不另立一项配置。

鉴权在解析请求体与校验之前：写请求缺凭据或凭据无效时先回 `401` / `502`，不关心请求体是否合法。身份云结果按下面的口径映射：

| 身份云情况 | 本服务响应 |
|---|---|
| 无 `Bearer` 头、非 Bearer 方案、401/403 且不是撤销或过期 | `401` `authorization_required` |
| 401/403 且错误码为 `token_revoked` / `token_expired` | `401` `token_revoked` / `401` `token_expired` |
| 超时、连不上、5xx、200 但响应不是合法 JSON 或缺 `sub` | `502` `auth_upstream_unavailable` |

## 跨域

浏览器端 lite 与 studio 和服务不同源，所有响应都带：

| 响应头 | 值 |
|---|---|
| `Access-Control-Allow-Origin` | `*` |
| `Access-Control-Allow-Methods` | `GET, POST, PUT, DELETE, OPTIONS` |
| `Access-Control-Allow-Headers` | `Content-Type, Authorization, If-Match` |
| `Access-Control-Expose-Headers` | `ETag` |

`OPTIONS` 预检直接回 `204`，不进鉴权与业务处理。任意来源放行是因为读公开、写靠 `Authorization` 判身份，不靠 Cookie。

## 请求体

`POST` / `PUT` 的请求体必须是恰好一个 JSON 对象：

| 情况 | 行为 |
|---|---|
| 未知字段 | 忽略 |
| 字段类型错误 | `400` `bad_request` |
| 请求体为空 | `400` `bad_request` |
| 根节点不是 JSON 对象（含 `null`、数组） | `400` `bad_request` |
| 存在多个 JSON 根值或尾随内容 | `400` `bad_request` |
| 请求体超过 1 MiB | `413` `payload_too_large` |

不校验请求头 `Content-Type`，只按 JSON 解析请求体。

---

## solutions

一条咨询方案，字段直接取标准库 `quanttide-consult-toolkit` 的 Go 包（`Solution`）——本服务不另立字段，lite 与其它语言包读的是同一份口径。

一个文件夹是一份方案，文件夹里的条目是它的子方案：`name` 顶层用目录名，子方案用 `{parent}-{child}`，`parent` 指回父方案。正文是 Markdown，按困境 → 原因 → 处方 → 反馈四段组织；验收标准写在 `## 反馈` 章节的任务列表里，由标准库 `criteria` 提取。

父子关系只做标准库定义的命名校验：`parent` 非空时 `name` 必须以 `{parent}-` 开头。服务端不检查 `parent` 是否指向已存在的方案，也不限制嵌套层级；删除或改名父方案不级联修改子方案，也不因此拒绝写操作。这些属于领域规则，若要收紧应在标准库定义，不在本服务另写一套。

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
| `POST /solutions` | 新建；不带 `id` 时服务端生成 UUID v4 | `201` + 单条 | `400` `401` `409` `413` `500` `502` |
| `GET /solutions/{id}` | 单条；响应带 `ETag` | `200` + 单条 | `404` `500` |
| `PUT /solutions/{id}` | 整条替换；`id` 以路径为准，body 里的 `id` 可省，带了与路径不一致回 400；带 `If-Match` 时做条件更新 | `200` + 单条 | `400` `401` `404` `412` `413` `500` `502` |
| `DELETE /solutions/{id}` | 删除 | `200` + `{"deleted":"<id>"}` | `401` `404` `500` `502` |

`GET /solutions` 无命中回空数组 `[]`，不回 `null`。`PUT` 是整条替换：未提交的可选字段按空值覆盖，不做局部合并，也不隐式保留旧值。

`POST` 不保证幂等：网络中断后重试，不带 `id` 可能建出两份；需要安全重试的客户端应自己生成并固定 `id`，重复提交会收到 `409 conflict`。

### 并发与版本（ETag / If-Match）

`GET /solutions/{id}`、`POST /solutions`、`PUT /solutions/{id}` 的成功响应带 `ETag`：当前方案内容的强版本标识（规范化 JSON 的 SHA-256）。读一次拿到值，改的时候放进 `If-Match` 头：

- 对得上 → 正常整条替换，响应带新 `ETag`；
- 对不上（别人先改过）→ `412 precondition_failed`，内容不被动；
- 不带 `If-Match` → 照旧无条件整条替换，老客户端（CLI、脚本）不受影响。

版本只存在于 HTTP 头，`Solution` 的字段口径不加版本字段。浏览器跨域要能读 `ETag`：响应带 `Access-Control-Expose-Headers: ETag`，预检放行 `If-Match`。

### 状态码与错误码

| 状态码 | code | 触发条件 |
|---|---|---|
| `400` | `bad_request` | 请求体不是恰好一个合法 JSON 对象 |
| `400` | `invalid_solution` | 标准库 `Solution.Validate` 不通过：`id` 不是 UUID、`title`/`name`/`content` 为空、子方案的 `name` 没带父前缀 |
| `400` | `invalid_id` | PUT 时 body 里的 `id` 与路径不一致 |
| `401` | `authorization_required` | 写操作没带令牌，或令牌无效 |
| `401` | `token_revoked` | 令牌已撤销，需重新创建 |
| `401` | `token_expired` | 令牌已过期，需重新创建 |
| `404` | `not_found` | `{id}` 不存在（GET / PUT / DELETE） |
| `409` | `conflict` | POST 时同 `id` 已存在 |
| `412` | `precondition_failed` | PUT 带了 `If-Match` 且与当前 `ETag` 不一致（方案已被别人改过） |
| `413` | `payload_too_large` | 请求体超过 1 MiB |
| `500` | `internal` | 生成 id 失败、落盘失败等服务内部错误；细节只进日志，不出接口 |
| `502` | `auth_upstream_unavailable` | 身份云不可用；身份判定不本地化，不放行 |

写操作先改内存、再整份落盘；落盘失败回滚内存并回 `500`，内存与磁盘不劈叉。写之前先认人，认不过连内存都不碰。

---

## consultations

一条咨询单：问题本身 + 实施状态 + 本单实施步骤 + 交付与反馈。咨询页看问题与状态，实施页看关联方案、实施步骤勾选、交付物与反馈，两者是同一条记录的不同投影，不拆成两张表。

与 `solutions` 一样：读公开、写要认人（`Authorization: Bearer` 回查身份云）；路径直挂根路径，不带 `/api/v1` 前缀。

### 字段

| 字段 | 类型 | 提交 | 说明 |
|---|---|---|---|
| `id` | string | 可省 | UUID；空串或纯空白时服务端生成 v4，提交了必须是合法 UUID |
| `question` | string | 必填 | 卡在哪里 |
| `hope` | string | 必填 | 希望有什么改善 |
| `background` | string | 可省 | 补充背景或资料 |
| `status` | string | 可省 | `pending` / `in_progress` / `verifying` / `resolved`；空或省略按 `pending` |
| `solution` | string | 可省 | 关联方案的 `name`；给了必须是已存在的方案，否则 `invalid_consultation` |
| `owner` | string | 可省 | 提问人 / 负责人；新建时留空由服务端按调用方身份补（用户名 → 邮箱 → `sub`） |
| `urgent` | bool | 可省 | 是否阻塞当前工作 |
| `reply` | string | 可省 | 顾问直接答复 |
| `checks` | []bool | 可省 | 实施步骤勾选，与 `steps` 一一对应 |
| `steps` | []string | 可省 | 本单的实施步骤（一行一步），针对这条问题从方案处方裁剪；缺省为空数组 |
| `delivery` | string | 可省 | 交付物说明或资料链接 |
| `feedback` | array | 可省 | 实施反馈，元素 `{result, note, proof, author}`；`author` 留空时服务端按调用方身份回填 |

服务端对字符串字段去首尾空白；`checks`、`steps` 与 `feedback` 缺省按空数组，不回 `null`。反馈作者由服务端记，客户端不填。另：客户端不填 `owner` 时，新建的咨询单 `owner` 记为调用方身份名。

更新咨询单时，请求体省略 `steps` 字段（旧客户端不认识该字段）会保留原步骤；显式传 `[]` 才清空，传非空数组则整组替换。

### 路由

| 方法与路径 | 用途 | 成功 | 失败 |
|---|---|---|---|
| `GET /consultations` | 列表，`?status=`、`?solution=`、`?owner=`、`?urgent=` 精确过滤；待响应在前，同状态按 `id` | `200` + 数组 | `400` `500` |
| `POST /consultations` | 新建；不带 `id` 时服务端生成 UUID v4 | `201` + 单条 | `400` `401` `409` `413` `500` `502` |
| `GET /consultations/{id}` | 单条；响应带 `ETag` | `200` + 单条 | `404` `500` |
| `PUT /consultations/{id}` | 整条替换；`id` 以路径为准，带 `If-Match` 时做条件更新 | `200` + 单条 | `400` `401` `404` `412` `413` `500` `502` |
| `DELETE /consultations/{id}` | 删除 | `200` + `{"deleted":"<id>"}` | `401` `404` `500` `502` |

`GET /consultations` 无命中回 `[]`，不回 `null`。`?urgent=` 只收 `true` / `false`（也收 `1` / `0`），其他值回 `400 invalid_query`。`PUT` 是整条替换，未提交的可选字段按空值覆盖，不做局部合并；例外是 `steps`：省略时保留旧值，显式 `[]` 才清空。

### 并发与版本

与 `solutions` 同一套：`GET /consultations/{id}`、`POST`、`PUT` 的成功响应带 `ETag`；`PUT` 带 `If-Match` 对不上当前版本时回 `412 precondition_failed`，不静默覆盖。

### 错误码

除与 `solutions` 共用的一族外：

| 状态码 | code | 触发条件 |
|---|---|---|
| `400` | `invalid_consultation` | `question` / `hope` 为空、状态不在四态、关联方案不存在、`id` 不是 UUID |
| `400` | `invalid_query` | `urgent` 不是可解析的布尔值 |
| `409` | `conflict` | POST 时同 `id` 已存在 |
| `412` | `precondition_failed` | `PUT` 带了 `If-Match` 且与当前 `ETag` 不一致 |

### 持久化

咨询清单单独落一个对象：file 驱动写 `data/consultations.json`，oss 驱动写同桶的 `consultations.json`（与方案清单 `solutions.json` 分开）。写操作同样「先改内存 → 整份落盘 → 失败回滚」。

路由表未匹配到路径或方法时，由 Go 的 `ServeMux` 直接回 `404` / `405`，不是上面的错误体；客户端按状态码兜底。

### 示例

```bash
# 新建（id 由服务端生成）
curl -s -X POST localhost:8080/solutions \
  -H 'Content-Type: application/json' \
  -H 'Authorization: Bearer <令牌>' \
  -d '{"name":"devops-engineering","title":"DevOps 工程","description":"从规划到监控的工程全流程规范","content":"## 困境\n\n发布总出事。"}'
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

## 持久化与一致性

数据整份驻留进程内存：启动时整份读入，写操作先改内存再整份覆盖存储，落盘失败回滚内存。`file` 驱动只用于本地与测试，生产走 `oss` 驱动。

当前契约只支持单实例部署：多个实例各自持有内存副本，并发写会互相覆盖，走共享 OSS 也一样。多实例支持不在本版范围内；将来换共享数据库时 HTTP API 契约保持不变。

---

## healthz

| 方法与路径 | 用途 | 成功 |
|---|---|---|
| `GET /healthz` | 存活检查 | `200` + `{"status":"ok"}` |

无查询参数，无失败分支。

## version

| 方法与路径 | 用途 | 成功 |
|---|---|---|
| `GET /version` | 版本号 | `200` + `{"version":"0.1.1"}` |

版本号出自 `src/provider/internal/version`，与 CHANGELOG 条目、tag `provider/v*` 三者一致；当前值为 `0.1.1`。
