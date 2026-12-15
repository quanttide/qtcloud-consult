# CHANGELOG

所有显著变更都将记录在此文件中。

格式基于 [Keep a Changelog](https://keepachangelog.com/zh-CN/1.0.0/)。

条目标题带 `provider/` 前缀，与 tag `provider/v*`、`internal/version` 三者一致。

---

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
