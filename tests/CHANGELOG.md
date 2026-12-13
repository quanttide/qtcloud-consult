# CHANGELOG

`tests/` 的变更记录。格式基于 [Keep a Changelog](https://keepachangelog.com/zh-CN/1.0.0/)。

## [tests/v0.1.0-alpha.1] - 2026-12-14

### Added

- 初始化跨组件验收测试：lite 种子 → CLI `publish` → provider 存取 → CLI `list`，覆盖认证、校验、`parent` 过滤、整条替换、删除与重启后仍在。
- 测试用 `t.TempDir()` 起临时数据文件与进程，不碰生产数据面，也不在仓内建 `tmp/`。
- 建立 `tests/VERSION` 与 tag `tests/v*` 的版本口径。
