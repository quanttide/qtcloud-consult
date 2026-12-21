# CHANGELOG

所有显著变更都将记录在此文件中。

格式基于 [Keep a Changelog](https://keepachangelog.com/zh-CN/1.0.0/)。

## [Unreleased]

## [0.1.1] - 2026-12-21

### Changed

- `api-references/provider.md`：咨询单补 `steps`（本单实施步骤）字段，说明与 `checks` 一一对应、新建缺省回 `[]`、更新省略时保留旧步骤、显式 `[]` 才清空。
- `api-references/cli.md`：补 `consultation steps`；`adopt` 说明按方案 `## 处方` 编号步骤初始化（无编号退回 `## 反馈` 验收标准）；`get` 显示步骤原文。
- `dev-guide/studio.md`：采用方案时生成可编辑本单实施清单，详情可编辑并勾选本单步骤，旧数据退回方案步骤。

## [0.1.0] - 2026-12-14

### Added

- 新增 `dev-guide/tests.md`：跨组件验收测试的结构、运行方式、双 CLI 对拍与发版口径；`myst.yml`、`index.md`、开发指南总览与 README 加入口。
- 新增 `user-guide/install.md`：CLI 安装（预编译二进制 / 源码）、验证、看与改方案、登录与换数据面；`myst.yml`、`index.md` 与 README 同步加入口。

### Changed

- `api-references/provider.md`、`api-references/cli.md` 与 `user-guide/solution.md`：方案正文口径同步为困境 → 原因 → 处方 → 反馈四段；CLI `update` 改为说明文件 id 与目标不一致直接报错、缺 id 时补目标 id。
- 开发指南按当前实现同步：provider 服务边界改为 lite 运行时从数据面取清单；lite 补顶部栏、详情与底部导航说明；site 改为解决方案孵化容器与四步故事；总览补编辑能力与验收测试入口。

## [0.1.0-alpha.2] - 2026-12-14

### Changed

- `api-references/cli.md` 重写：命令行重组为 `solution list / get / create / update / delete`，删掉 `list` 与 `publish`，补全局参数与认证两节。
- `user-guide/solution.md` 重写：档案摘录成单条 JSON、`solution create` 单条上架；种子入库与 lite 发版步骤移除，指向 lite 开发指南。
- 开发指南同步：cli 页的结构与加子命令流程、lite 页的清单正本与构建期变量、总览表与各页描述。

## [0.1.0-alpha.1] - 2026-12-14

### Added

- 文档站上线：MyST 配置、按用户指南 / 开发指南 / 参考三路的目录，发布到 `docs.consult.cloud.quanttide.com`。
