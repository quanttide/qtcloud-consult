# 开发指南

量潮咨询云的开发指引。

## 五个组件

| 组件 | 路径 | 语言 | 干什么 | 线上 |
|------|------|------|--------|------|
| provider | `src/provider` | Go | 方案数据面：`/solutions` 增删改查，数据落 OSS 桶 | `api.quanttide.com/qtcloud-consult` |
| lite | `src/lite` | React + TS | 方案清单站，底部双导航：方案公开看，我的要登录 | `lite.consult.cloud.quanttide.com` |
| site | `src/site` | React + TS | 产品站：解决方案的孵化容器，讲四步故事，入口指 lite | `consult.cloud.quanttide.com` |
| studio | `src/studio` | Flutter | 咨询工作台：咨询 / 方案 / 实施三页，读写方案与咨询清单 | `studio.consult.cloud.quanttide.com` |
| cli | `src/cli` | Rust | 命令行：`solution list / get / create / update / delete` 对着数据面看方案、改方案 | GitHub Releases 二进制 |

跨组件验收测试在 `tests/`（Go）：把 provider、CLI 与标准库契约串成一条真进程链路，并在聚合检出里对拍 `qtcloud-consult` 与 `qtconsult` 两个 CLI。

## 文档

- [provider.md](provider.md) — provider 目录落位、怎么加一个资源、认证与存储边界
- [cli.md](cli.md) — CLI 分层、仓储实现与发版
- [lite.md](lite.md) — lite 的数据来源、底部双导航与登录门
- [studio.md](studio.md) — studio 的结构、构建参数与测试
- [site.md](site.md) — site 的孵化容器定位与不接登录的理由
- [tests.md](tests.md) — 跨组件验收链路、双 CLI 对拍与发版

## 分界

- **数据正本**：桶 `qtcloud-consult-provider` 的对象 `solutions.json`；lite 不存方案数据，运行时从数据面取
- **字段口径**：标准库 `quanttide-consult-toolkit`，provider 用 Go 包、lite 用 npm 包，两边同一份
- **认证**：读公开、写要身份云 Bearer；site 不接登录，lite 与 studio 要
