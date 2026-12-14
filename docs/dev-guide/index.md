# 开发指南

量潮咨询云的开发指引。

## 五个组件

| 组件 | 路径 | 语言 | 干什么 | 线上 |
|------|------|------|--------|------|
| provider | `src/provider` | Go | 方案数据面：`/solutions` 增删改查，数据落 OSS 桶 | `api.quanttide.com/qtcloud-consult` |
| lite | `src/lite` | React + TS | 方案清单站，登录后看清单 | `lite.consult.cloud.quanttide.com` |
| site | `src/site` | React + TS | 产品站：讲清单结构与看写两条路，入口指 lite | `consult.cloud.quanttide.com` |
| studio | `src/studio` | Flutter | 方案台账，登录后读 `GET /solutions` | `studio.consult.cloud.quanttide.com` |
| cli | `src/cli` | Rust | 命令行：`solution list / get / create / update / delete` 对着数据面看方案、改方案 | GitHub Releases 二进制 |

## 文档

- [provider.md](provider.md) — provider 目录落位、怎么加一个资源、认证与存储边界
- [cli.md](cli.md) — CLI 分层、上架计划怎么算、发版与二进制矩阵
- [lite.md](lite.md) — lite 的数据来源与登录门
- [studio.md](studio.md) — studio 的结构、构建参数与测试
- [site.md](site.md) — site 的定位与不接登录的理由

## 分界

- **数据正本**：桶 `qtcloud-consult-provider` 的对象 `solutions.json`；lite 的 `data/solutions.json` 是清单，改它要重发 lite
- **字段口径**：标准库 `quanttide-consult-toolkit`，provider 用 Go 包、lite 用 npm 包，两边同一份
- **认证**：读公开、写要身份云 Bearer；site 不接登录，lite 与 studio 要
