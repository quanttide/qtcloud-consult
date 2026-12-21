# STATUS

> 快照日期：2026-12-21
> 最新主仓 commit：见 `git log -1`
> 主仓版本：`v0.1.0`

## `src/provider`

方案与咨询数据面（Go）：`/solutions` 与 `/consultations` 增删改查，数据落 OSS 桶；方案清单与咨询清单是正本。

- 线上数据：7 条方案（新增 `organization-management`、`product-development`）；3 条咨询均已 adopt 到对应方案、进入实施中（各 5 条验收勾选）
- 版本：`0.1.4`
- 发布：`provider/v*` → Deploy Provider（镜像推 ACR → terraform apply → 回读版本）
- 线上：`api.quanttide.com/qtcloud-consult`（含 5 条 consultations 网关路由；
  `GET /consultations` 200、无令牌写 401、带令牌写 201；
  `PUT` 带 `If-Match`，陈旧 ETag 回 412；
  `GET` 查询参数经网关透传：`/consultations` 的 `status` / `solution` / `owner` / `urgent`、`/solutions` 的 `parent`；
  新建 `owner` 留空按调用方身份补、反馈 `author` 由身份回填）

## `src/cli`

命令行（Rust）：`solution list / get / create / update / delete` 对着数据面看方案、改方案；`consultation list / get / create / reply / adopt / check / deliver / feedback / delete` 查看团队成员的咨询并回答。

- 版本：`0.1.2`
- 发布：`cli/v*` → release-cli（版本门禁 → fmt/test/clippy → 五平台二进制 → GitHub Release 资产，并 publish crates.io）
- 线上：crates.io `qtcloud-consult-cli` 0.1.2、GitHub Release `cli/v0.1.2`；线上实测 `consultation` 创建 → 答复 → 反馈 → 实施勾选 / 交付 → 删除全链路通过

## `src/lite`

方案清单站（Vite + React），方案页公开看、我的页登录。

- 版本：`0.1.4`
- 数据：运行时 `GET ${PROVIDER}/solutions`，不打包方案内容，仓内不留方案数据
- 发布：`lite/v*` → Deploy Lite（构建 → 桶 → CDN）
- 线上：`lite.consult.cloud.quanttide.com`

## `src/site`

产品站（Vite + React），解决方案的孵化容器，只做介绍，不接登录。

- 版本：`0.1.0`
- 发布：`site/v*` → Deploy Site（terraform 建桶 / CDN / DNS → 构建上传 → 刷新 CDN）
- 线上：`consult.cloud.quanttide.com`（https 200，HTTP 301 跳 HTTPS；证书 ZeroSSL，已装续期重绑钩子）

## `src/studio`

咨询工作台（Flutter Web），咨询 / 方案 / 实施三页：咨询页可提出问题、四态筛选与「只看我的」，详情串起响应、按验收标准勾选、提交交付物与反馈（反馈显示作者），右上角可确认删除并返回清单，写操作接 provider `/consultations` 并沿用 ETag / If-Match；方案页可看详情、编辑与发起咨询；登录身份写入咨询 `owner`；界面与表单参考 Studio 原型统一（浅绿底、描边圆角卡片、标签在输入框上方、圆角弹窗）。

- 版本：`0.1.4`
- 发布：`studio/v*` → Deploy Studio（terraform studio 资源 → `flutter build web` → 桶 → CDN）
- 线上：`studio.consult.cloud.quanttide.com`（http / https 均 200，HTTP 301 跳 HTTPS；证书 ZeroSSL；`version.json` 回读到 `0.1.4`，产物含 `consultation-delete-button` 与 `studio-dialog-close`）

## `tests`

跨组件验收测试（Go）：合成方案夹具 → CLI solution create → provider 存取 → CLI solution list。

- 版本：`0.1.0`
- 发布：`tests/v*` → Tests（版本一致 → go test）
- 线上：本机

## `docs`

产品文档（MyST）。

- 版本：`0.1.0`
- 发布：`docs/v*` → Deploy Docs（`myst build --html` → terraform docs 资源 → 桶 → CDN）
- 线上：`docs.consult.cloud.quanttide.com`
