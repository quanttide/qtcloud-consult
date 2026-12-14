# CHANGELOG

所有显著变更都将记录在此文件中。

格式基于 [Keep a Changelog](https://keepachangelog.com/zh-CN/1.0.0/)。

## [Unreleased]

### Added

- 新增 `user-guide/install.md`：CLI 安装（预编译二进制 / 源码）、验证、看与改方案、登录与换数据面；`myst.yml`、`index.md` 与 README 同步加入口。

## [0.1.0-alpha.2] - 2026-12-14

### Changed

- `api-references/cli.md` 重写：命令行重组为 `solution list / get / create / update / delete`，删掉 `list` 与 `publish`，补全局参数与认证两节。
- `user-guide/solution.md` 重写：档案摘录成单条 JSON、`solution create` 单条上架；种子入库与 lite 发版步骤移除，指向 lite 开发指南。
- 开发指南同步：cli 页的结构与加子命令流程、lite 页的清单正本与构建期变量、总览表与各页描述。

## [0.1.0-alpha.1] - 2026-12-14

### Added

- 文档站上线：MyST 配置、按用户指南 / 开发指南 / 参考三路的目录，发布到 `docs.consult.cloud.quanttide.com`。
