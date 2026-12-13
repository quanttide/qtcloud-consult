# CHANGELOG

所有显著变更都将记录在此文件中。

格式基于 [Keep a Changelog](https://keepachangelog.com/zh-CN/1.0.0/)。

条目标题带 `provider/` 前缀，与 tag `provider/v*`、`internal/version` 三者一致。

---

## [Unreleased]

### Changed

- 文档上移到仓根 `docs/`：`user-guide/provider.md`、`dev-guide/provider.md`、`api-references/provider.md`

## [provider/v0.1.0-alpha.1] - 2026-12-11

### Added

- solutions 资源 CRUD：`GET|POST /solutions`、`GET|PUT|DELETE /solutions/{id}`，id 与时间戳服务端生成，写操作整份落盘、失败回滚内存
- 两个存储驱动：`file`（本地开发与测试）、`oss`（生产，缺桶名或缺凭证直接拒绝启动）
- `GET /healthz` 存活检查与 `GET /version` 版本号（与 CHANGELOG、tag 三者一致）
- 三段式配置：默认值 → `CONFIG_PATH` JSON → 环境变量逐项覆盖，不合法即启动失败
