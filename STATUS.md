# STATUS

> 更新日期：2026-12-14
> 最新 commit：ef03abd

## `src/provider`

方案数据面（Go）：`/solutions` 增删改查，数据落 OSS 桶。

- 版本：`0.1.0-alpha.3`
- 发布：`provider/v*` → Deploy Provider（镜像推 ACR → terraform apply → 回读版本）
- 线上：`api.quanttide.com/qtcloud-consult`

## `src/cli`

命令行（Rust）：`list` 看清单、`publish` 把 lite 清单推到数据面。

- 版本：`0.1.0-alpha.3`
- 发布：`cli/v*` tag（不发包仓库，`cargo install --path src/cli`）
- 线上：本机

## `src/lite`

方案清单站（Vite + React），要登录才出清单。

- 版本：`0.1.0-beta.5`
- 发布：`lite/v*` → Deploy Lite（构建 → 桶 → CDN）
- 线上：`lite.consult.cloud.quanttide.com`

## `src/site`

产品站（Vite + React），只做介绍，不接登录。

- 版本：`0.1.0-alpha.1`
- 发布：`site/v*` → Deploy Site（terraform 建桶 / CDN / DNS → 构建上传 → 刷新 CDN）
- 线上：`consult.cloud.quanttide.com`（http 200；https 未通，证书没绑）

## `src/studio`

方案台账（Flutter Web），要登录才出台账。

- 版本：`0.1.0-alpha.2`
- 发布：`studio/v*` → Deploy Studio（terraform studio 资源 → `flutter build web` → 桶 → CDN）
- 线上：`studio.consult.cloud.quanttide.com`（http / https 均 200，HTTP 301 跳 HTTPS；证书 ZeroSSL，有效至 2027-03-13）

## `docs`

产品文档（MyST）。

- 版本：`0.1.0-alpha.1`
- 发布：`docs/v*` → Deploy Docs（`myst build --html` → terraform docs 资源 → 桶 → CDN）
- 线上：`docs.consult.cloud.quanttide.com`
