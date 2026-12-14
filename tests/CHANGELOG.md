# CHANGELOG

`tests/` 的变更记录。格式基于 [Keep a Changelog](https://keepachangelog.com/zh-CN/1.0.0/)。

## [Unreleased]

### Changed

- 跟进 CLI 命令重组：阶段 3/4/9/10/12 从 `publish` / `list` 换成 `solution create / get / update / delete / list`，新增 `--parent` 过滤与「文件 id 与目标不一致」断言。

## [tests/v0.1.0-alpha.1] - 2026-12-14

### Added

- 初始化跨组件验收测试：lite 种子 → CLI `publish` → provider 存取 → CLI `list`，覆盖认证、校验、`parent` 过滤、整条替换、删除与重启后仍在。
- 测试用 `t.TempDir()` 起临时数据文件与进程，不碰生产数据面，也不在仓内建 `tmp/`。
- 建立 `tests/VERSION` 与 tag `tests/v*` 的版本口径。
