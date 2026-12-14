# STATUS

> 更新日期：2026-12-14
> 最新 commit：b3363e1

## `src/provider`

方案数据面（Go）：`/solutions` 增删改查，数据落 OSS 桶；清单正本在这里。

- 版本：`0.1.0-alpha.4`
- 发布：`provider/v*` → Deploy Provider（镜像推 ACR → terraform apply → 回读版本）
- 线上：`api.quanttide.com/qtcloud-consult`

## `src/cli`

命令行（Rust）：`solution list / get / create / update / delete` 对着数据面看方案、改方案。

- 版本：`0.1.0-alpha.4`
- 发布：`cli/v*` → release-cli（版本门禁 → fmt/test/clippy → 五平台二进制 → GitHub Release 资产）
- 线上：本机

## `src/lite`

方案清单站（Vite + React），要登录才出清单。

- 版本：`0.1.0-rc.4`
- 数据：运行时 `GET ${PROVIDER}/solutions`，不打包方案内容；`src/data/solutions.json` 只是种子
- 发布：`lite/v*` → Deploy Lite（构建 → 桶 → CDN）
- 线上：`lite.consult.cloud.quanttide.com`

## `src/site`

产品站（Vite + React），只做介绍，不接登录。

- 版本：`0.1.0-alpha.1`
- 发布：`site/v*` → Deploy Site（terraform 建桶 / CDN / DNS → 构建上传 → 刷新 CDN）
- 线上：`consult.cloud.quanttide.com`（https 200，HTTP 301 跳 HTTPS；证书 ZeroSSL，已装续期重绑钩子）

## `src/studio`

方案台账（Flutter Web），要登录才出台账。

- 版本：`0.1.0-alpha.2`
- 发布：`studio/v*` → Deploy Studio（terraform studio 资源 → `flutter build web` → 桶 → CDN）
- 线上：`studio.consult.cloud.quanttide.com`（http / https 均 200，HTTP 301 跳 HTTPS；证书 ZeroSSL，有效至 2027-03-13）

## `tests`

跨组件验收测试（Go）：lite 种子 → CLI solution create → provider 存取 → CLI solution list。

- 版本：`0.1.0-alpha.1`
- 发布：`tests/v*` → Tests（版本一致 → go test）
- 线上：本机

## `docs`

产品文档（MyST）。

- 版本：`0.1.0-alpha.1`
- 发布：`docs/v*` → Deploy Docs（`myst build --html` → terraform docs 资源 → 桶 → CDN）
- 线上：`docs.consult.cloud.quanttide.com`
