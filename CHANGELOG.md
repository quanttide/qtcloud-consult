# CHANGELOG

所有显著变更都将记录在此文件中。

格式基于 [Keep a Changelog](https://keepachangelog.com/zh-CN/1.0.0/)。

---

## [Unreleased]

- provider 文档上移到仓根 `docs/`：用户指南、开发指南、API 参考按 scope 分文件
- lite 方案数据模型调整：`name` / `title` / `description` / `content`，正文合并为 Markdown；移除方向、状态与事实源字段
- lite 引入标准库 `quanttide-consult@0.1.0-alpha.1` 的 `Solution` 类型
- lite 代码与数据分离：方案数据移到 `src/lite/src/data/solutions.json`，`solutions.ts` 只留类型与读取入口
- 初始化：qtcloud-consult 仓骨架与 src/lite 解决方案清单
- src/lite 上架 DevOps 工程方案
