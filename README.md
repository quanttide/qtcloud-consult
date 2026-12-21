# qtcloud-consult

量潮咨询云应用。当前提供五件交付物，外加一层跨组件验收测试：

- **site**（`src/site`）——产品站（Vite + React）：解决方案的孵化容器，讲四步故事，入口指向 lite。
- **cli**（`src/cli`）——命令行（Rust）：`solution list / get / create / update / delete` 对着数据面看方案、改方案；`consultation list / get / reply / adopt / check / deliver / feedback` 查看团队成员的咨询并回答。
- **lite**（`src/lite`）——解决方案清单站（Vite + React）：运行时从 provider 取清单，方案页公开看、我的页登录；点卡片进 Markdown 详情。
- **studio**（`src/studio`）——咨询工作台（Flutter Web）：登录后分「咨询 / 方案 / 实施」三页；咨询与实施读写 provider 的咨询清单（提出问题、选方案开始实施、勾选验收、交付与反馈），方案页列方案、响应式卡片与详情、Markdown 渲染与完整编辑，并可从方案发起咨询。
- **provider**（`src/provider`）——数据面服务（Go）：方案与咨询清单正本在这里，lite / studio / cli 经接口读写，改内容不用发版前端。模块 `github.com/quanttide/qtcloud-consult-provider`，二进制 `qtcloud-consult-provider`，环境变量前缀 `QTCLOUD_CONSULT_`（OSS 凭证沿用组织统一的 `QTCLOUD_OSS_`）。
- **tests**（`tests`）——跨组件验收测试（Go）：合成方案夹具 → CLI solution create → provider 存取 → CLI solution list，重启后仍在；聚合检出下对拍两个 CLI。

## 目录

- `docs` — 产品文档（MyST）：方案上线指南、开发指南、API 参考，线上 [docs.consult.cloud.quanttide.com](https://docs.consult.cloud.quanttide.com)
- `src/site` — 产品站（Vite + React，见其 [README](src/site/README.md)）
- `src/cli` — 命令行工具（Rust，见其 [README](src/cli/README.md)）
- `src/lite` — 解决方案清单站（Vite + React）
- `src/studio` — 咨询工作台（Flutter，见其 [README](src/studio/README.md)）
- `src/provider` — 解决方案清单数据面服务（Go，见其 [README](src/provider/README.md)）
- `tests` — 跨组件验收测试（Go，见其 [README](tests/README.md)）
- `manifests/terraform` — 基础设施：数据桶 `qtcloud-consult-provider`、FC 函数 `qtcloud-consult-prod`、HTTP 触发器，以及站点桶 `qtcloud-consult-site` / `qtcloud-consult-studio` 与它们的 CDN、DNS（状态键 `qtcloud-consult/provider.tfstate`，各 workflow 只 apply 自己的资源）

## 文档

- [文档总览](docs/index.md) — 五个组件与验收测试各干什么、怎么用、怎么改
- [安装与使用](docs/user-guide/install.md) — 安装 CLI，看方案、改方案
- [方案上线指南](docs/user-guide/solution.md) — 档案摘录成单条 JSON，`solution create` 上架到数据面
- [开发指南总览](docs/dev-guide/index.md) — 五个组件、验收测试、字段口径与认证分界
- [跨组件验收测试开发指南](docs/dev-guide/tests.md) — 验收链路、双 CLI 对拍与发版
- [API 参考](docs/api-references/provider.md) — 路由、字段、状态码与错误码
- [命令行用法](docs/api-references/cli.md) — `solution list / get / create / update / delete`
- [在线文档](https://docs.consult.cloud.quanttide.com) — 同一份文档的 MyST 站点
- [STATUS.md](STATUS.md) — 各 scope 的版本与线上状态快照

## docs 部署

推 `docs/v<版本>` 标签触发 [deploy-docs.yml](.github/workflows/deploy-docs.yml)：`myst build --html` → terraform 只 apply docs 资源（桶 `qtcloud-consult-docs`、CDN、DNS）→ 上传 OSS → 刷新 CDN `docs.consult.cloud.quanttide.com`。

首次部署同样只建桶 / CDN / DNS；证书绑定后再单独 apply `https_force`。

## provider 命令

```bash
cd src/provider
go build ./... && go vet ./... && go test ./...   # 本地检查三条
go run ./cmd/server                                # 起服务（file 驱动）

# 发版：版本号改 internal/version，CHANGELOG 加 provider/v* 一节，
# 打 provider/v<版本> tag（如 provider/v0.1.0-alpha.1）
```

## tests 验收

```bash
cd tests
go test ./...        # 现场构建 provider 与 CLI，跑完整链路
```

测试只在本机起进程与假身份云，不访问生产数据面。发版三处一致：`tests/VERSION`、`tests/CHANGELOG.md`、`tests/v<版本>` 标签。

## site 部署

推 `site/v<版本>` 标签触发 [deploy-site.yml](.github/workflows/deploy-site.yml)：质量门禁（lint / test）→ terraform 只 apply site 资源（桶 `qtcloud-consult-site`、CDN、DNS）→ 构建 `src/site` 上传 OSS → 刷新 CDN `consult.cloud.quanttide.com`。

首次部署只建桶 / CDN / DNS；acme.sh 签发单域名证书并绑定 CDN 后，再单独 apply `https_force`。

## studio 部署

推 `studio/v<版本>` 标签触发 [deploy-studio.yml](.github/workflows/deploy-studio.yml)：质量门禁（analyze / test / 版本一致）→ terraform 只 apply studio 资源（桶 `qtcloud-consult-studio`、CDN、DNS）→ `flutter build web` 上传 OSS → 刷新 CDN `studio.consult.cloud.quanttide.com`。

provider 地址经仓库变量 `QTCLOUD_CONSULT_PROVIDER_URL` 在构建时注入；首次部署同样只建桶 / CDN / DNS。

## provider 地址

生产走 API 网关（传统网关组 `qtcloud`，路由手动配置，不在 terraform state 里）：

```text
GET    https://api.quanttide.com/qtcloud-consult/healthz
GET    https://api.quanttide.com/qtcloud-consult/version
GET    https://api.quanttide.com/qtcloud-consult/solutions
POST   https://api.quanttide.com/qtcloud-consult/solutions
GET    https://api.quanttide.com/qtcloud-consult/solutions/{id}
PUT    https://api.quanttide.com/qtcloud-consult/solutions/{id}
DELETE https://api.quanttide.com/qtcloud-consult/solutions/{id}
```

读公开、写要认证。网关清单记在 `manifests/terraform/outputs.tf` 的 `apigateway_apis`（审计用）；改路由走 `aliyun cloudapi`，`terraform apply` 不会带上它。

## provider 部署

推 `provider/v<版本>` 标签触发 [deploy-provider.yml](.github/workflows/deploy-provider.yml)：质量门禁 → 镜像推 ACR（tag `<版本>-<短commit>`）→ terraform 只 apply provider 资源 → 回读 `/healthz`、`/version`。

数据正本在桶 `qtcloud-consult-provider` 的对象 `solutions.json`：改内容 = 传对象，不发镜像版本。桶私有，读写在 FC 内完成。

## 许可

[Apache 2.0](LICENSE)
