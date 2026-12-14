# CHANGELOG

`tests/` 的变更记录。格式基于 [Keep a Changelog](https://keepachangelog.com/zh-CN/1.0.0/)。

## [Unreleased]

## [tests/v0.1.0] - 2026-12-14

### Added

- 新增 `parity_test.go`：聚合检出下构建 `qtconsult` CLI，用同一份种子跑同一串 solution 操作，逐步骤比较两个 CLI 的输出与退出码（provider 地址归一）；单仓检出跳过。

### Changed

- 验收夹具改为测试内联合成方案，不再读 lite 的 `solutions.json`；仓内不留数据面清单副本
- 跟进 CLI 命令重组：阶段 3/4/9/10/12 从 `publish` / `list` 换成 `solution create / get / update / delete / list`，新增 `--parent` 过滤与「文件 id 与目标不一致」断言。
- 依赖的标准库 Go 包从 `v0.1.0-beta.1` 升到 `v0.1.1`，与 provider 当前契约一致。

## [tests/v0.1.0-alpha.1] - 2026-12-14

### Added

- 初始化跨组件验收测试：lite 种子 → CLI `publish` → provider 存取 → CLI `list`，覆盖认证、校验、`parent` 过滤、整条替换、删除与重启后仍在。
- 测试用 `t.TempDir()` 起临时数据文件与进程，不碰生产数据面，也不在仓内建 `tmp/`。
- 建立 `tests/VERSION` 与 tag `tests/v*` 的版本口径。
