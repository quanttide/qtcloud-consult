# AGENTS

qtcloud-consult 仓的 AI 代理工作约定。

## 仓库是什么

本仓是量潮咨询云应用，五个交付成员，外加一层跨组件验收测试：

- `src/provider` —— 解决方案清单的数据面服务（Go）：接口提交方案，持久化走 file/oss 两个驱动。
- `src/lite` —— 解决方案清单静态站（Vite + React）：运行时从 provider 取清单出页面。
- `src/site` —— 产品站（Vite + React）：讲清单的三层结构与看写两条路，入口指向 lite。
- `src/studio` —— 方案台账（Flutter）：列 provider 里的全部方案，点开看正文；首版只读。
- `src/cli` —— 命令行（Rust）：对着数据面看方案、改方案；provider 只存取，不判断哪条该上架。
- `tests` —— 跨组件验收测试（Go）：合成方案夹具 → CLI solution create → provider 存取 → CLI solution list，重启后仍在。

## 关键文件

| 文件 | 用途 |
|---|---|
| [README.md](README.md) | 各成员的总览与 provider 命令 |
| [CONTRIBUTING.md](CONTRIBUTING.md) | 数据纪律、运行命令、代码规范、发布流程——**提交前必读** |
| [CHANGELOG.md](CHANGELOG.md) | 仓级变更记录 |
| `src/provider/README.md` | provider 路由表、环境变量表、验证命令 |
| `src/provider/CHANGELOG.md` | provider 版本条目（`provider/v*`） |
| `src/site/README.md` | 产品站页面结构、内容源与开发命令 |
| `src/site/CHANGELOG.md` | 产品站版本条目（`site/v*`） |
| `src/studio/README.md` | 方案台账结构、运行命令与部署 |
| `src/studio/CHANGELOG.md` | Studio 版本条目（`studio/v*`） |
| `src/cli/README.md` | CLI 用法：`solution list / get / create / update / delete`、方案文件、登录 |
| `src/cli/CHANGELOG.md` | CLI 版本条目（`cli/v*`） |
| `tests/README.md` | 验收链路、运行命令与发版口径 |
| `tests/CHANGELOG.md` | 验收测试版本条目（`tests/v*`） |
| `docs/` | 产品文档：方案上线指南，provider 开发指南与 API 参考 |

## 工作纪律

- 改 provider 代码后跑 `go build ./...`、`go vet ./...`、`go test ./...`，三条全绿才收工。
- 改 site 代码后跑 `npm test`、`npm run lint`、`npm run build`，三条全绿才收工。
- 改 studio 代码后跑 `flutter analyze`、`flutter test`、`flutter build web`，三条全绿才收工。
- 改 cli 代码后跑 `cargo test`、`cargo clippy --all-targets -- -D warnings`、`cargo fmt --check`，三条全绿才收工。
- 改 tests 后跑 `cd tests && go test ./...`，全绿才收工；它会现场构建 provider 与 CLI。
- 发版：版本号改 `src/provider/internal/version`，CHANGELOG 加 `provider/v*` 一节，打 `provider/v*` 标签；三处一致。
- site 发版：`src/site/package.json`、`src/site/CHANGELOG.md`、`site/v*` 标签三处一致；首次部署后证书绑定前不 apply `https_force`。
- studio 发版：`src/studio/pubspec.yaml`、`src/studio/CHANGELOG.md`、`studio/v*` 标签三处一致；首次部署后证书绑定前不 apply `https_force`。
- tests 发版：`tests/VERSION`、`tests/CHANGELOG.md`、`tests/v*` 标签三处一致。
- 密钥只经环境变量注入（`QTCLOUD_OSS_*`），不写进代码、不进镜像层、不进文档。
- 登录：lite 与 studio 要接身份云（lite 用 `VITE_QTCLOUD_AUTH_BASE_URL`，studio 用 `QTCLOUD_AUTH_BASE_URL` 构建参数）；site 不接，它只做产品介绍。

## 提交纪律

- Conventional Commits，中文描述（如 `docs(provider): 补齐容器化与文档`）。
- CHANGELOG 随发版同步：发版那一次提交里，`src/provider/CHANGELOG.md` 的条目与 tag 同步落地。
- 不动 `src/lite`、`src/site`、`src/studio`、`src/cli` 与它们未推送的提交；不 push、不打 tag、不改版本号，除非用户明示。
