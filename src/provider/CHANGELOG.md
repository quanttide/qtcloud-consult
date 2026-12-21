# CHANGELOG

所有显著变更都将记录在此文件中。

格式基于 [Keep a Changelog](https://keepachangelog.com/zh-CN/1.0.0/)。

条目标题带 `provider/` 前缀，与 tag `provider/v*`、`internal/version` 三者一致。

---

## [provider/v0.1.5] - 2026-12-21

### Added

- 咨询单新增 `steps`（本单实施步骤，字符串数组，与 `checks` 一一对应，针对具体问题从方案处方裁剪）：新建缺省回 `[]`；更新时请求体省略 `steps` 保留旧步骤（兼容不认识该字段的旧客户端），显式传 `[]` 才清空，传非空数组则整组替换。
- 服务端加载旧咨询数据时为缺省的 `checks` 与 `steps` 补空数组，响应不回 `null`。

## [provider/v0.1.4] - 2026-12-21

### Changed

- `GET /consultations` 新增 `?owner=`（精确匹配提问人）与 `?urgent=`（`true` / `false`）过滤，非法 `urgent` 回 `400 invalid_query`。
- 新建咨询单时 `owner` 留空由服务端按调用方身份补（用户名 → 邮箱 → `sub`）；反馈条目新增可选 `author`，写入时按调用方身份回填。

## [provider/v0.1.3] - 2026-12-21

### Added

- 新增 `consultations` 资源：`GET /consultations`、`POST /consultations`、`GET / PUT / DELETE /consultations/{id}`，覆盖问题、期望、背景、四态状态、关联方案、实施勾选、交付与反馈；`GET` 支持 `?status=` 与 `?solution=` 过滤，待响应在前排序。
- 咨询单校验：`question` / `hope` 必填，状态须在四态之内，关联方案名不存在回 `400 invalid_consultation`；写操作要登录令牌。
- 咨询清单单独落盘：file 用 `consultations.json`，oss 用同桶另一对象键；配置新增 `QTCLOUD_CONSULT_CONSULTATIONS_PATH` / `QTCLOUD_CONSULT_CONSULTATIONS_KEY`。
- 咨询写入沿用 `ETag` / `If-Match` 条件更新，冲突回 `412 precondition_failed`。

## [provider/v0.1.2] - 2026-12-15

### Added

- 条件更新：`GET /solutions/{id}`、`POST /solutions`、`PUT /solutions/{id}` 成功响应带 `ETag`；`PUT` 带 `If-Match` 时与当前内容不一致回 `412 precondition_failed`，不带照旧整条替换（CLI 等老客户端不受影响）。
- CORS 放行 `If-Match` 并经 `Access-Control-Expose-Headers` 暴露 `ETag`，浏览器端可读版本标识。

## [provider/v0.1.1] - 2026-12-14

### Changed

- 标准库 `quanttide-consult-toolkit` Go 包从 `v0.1.0-rc.1` 升到正式版 `v0.1.1`

## [provider/v0.1.0] - 2026-12-14

### Added

- 首个正式版：`/solutions` 增删改查、读公开写认证、CORS、严格 JSON 请求体与 `Cache-Control: no-store`，形成首个稳定 HTTP API 契约（见 `docs/api-references/provider.md`）

## [provider/v0.1.0-rc.1] - 2026-12-14

### Added

- 请求体收紧为恰好一个 JSON 对象：空体、非对象根、字段类型错误、多个根值或尾随内容一律 400 `bad_request`，未知字段忽略；请求体超过 1 MiB 回 413 `payload_too_large`
- 所有 API 响应带 `Cache-Control: no-store`

## [provider/v0.1.0-beta.1] - 2026-12-14

### Changed

- 标准库 `quanttide-consult-toolkit` Go 包从 `v0.1.0-beta.1` 升到 `v0.1.0-rc.1`，与 qtconsult provider 使用同一版领域契约
- 文档上移到仓根 `docs/`：`dev-guide/provider.md`、`api-references/provider.md`

## [provider/v0.1.0-alpha.4] - 2026-12-14

- 新增 CORS 中间件：`Access-Control-Allow-Origin: *`、放行 `Content-Type` 与 `Authorization`，OPTIONS 预检回 204。lite 与 studio 和服务不同源，前端直接 fetch 需要它。

## [provider/v0.1.0-alpha.3] - 2026-12-14

### Added

- 接入账号系统：写操作（POST / PUT / DELETE）带 `Authorization: Bearer <令牌>`，服务端回查身份云 `/userinfo`；读操作保持公开
- 身份云地址由 `QTCLOUD_CONSULT_API_BASE_URL` 派生成 `<base>/qtcloud-auth`；依赖 `quanttide-auth-toolkit/packages/go v0.1.0`
- 认证失败口径：`token_revoked` / `token_expired` / `authorization_required`（401），身份云不可用 `auth_upstream_unavailable`（502，不放行）

## [provider/v0.1.0-alpha.2] - 2026-12-13

### Changed

- `Solution` 改为标准库 `quanttide-consult-toolkit` 的 Go 包（`v0.1.0-beta.1`）类型别名，字段为 `id` / `name` / `parent` / `title` / `description` / `content`；去掉 `direction`、`status`、`summary`、`steps`、`source`、`sourceLabel` 与服务端 `createdAt`/`updatedAt`
- `id` 改 UUID：客户端可自带，不提交时服务端生成 v4
- 列表过滤从 `?direction=` 改为 `?parent=`，按 `name` 排序
- 校验直接调标准库 `Validate`：`id` 不是 UUID、`name`/`title`/`content` 为空、子方案名没带父前缀，一律 400 `invalid_solution`；PUT 时 body 的 `id` 与路径不一致 400 `invalid_id`；POST 同 id 409 `conflict`
- 启动加载时逐条跑 `Validate`，落盘里有一条不合约就不启动

## [provider/v0.1.0-alpha.1] - 2026-12-11

### Added

- solutions 资源 CRUD：`GET|POST /solutions`、`GET|PUT|DELETE /solutions/{id}`，id 与时间戳服务端生成，写操作整份落盘、失败回滚内存
- 两个存储驱动：`file`（本地开发与测试）、`oss`（生产，缺桶名或缺凭证直接拒绝启动）
- `GET /healthz` 存活检查与 `GET /version` 版本号（与 CHANGELOG、tag 三者一致）
- 三段式配置：默认值 → `CONFIG_PATH` JSON → 环境变量逐项覆盖，不合法即启动失败
