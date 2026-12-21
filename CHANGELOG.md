# CHANGELOG

所有显著变更都将记录在此文件中。

格式基于 [Keep a Changelog](https://keepachangelog.com/zh-CN/1.0.0/)。

---

## [Unreleased]

### Added

- **咨询单实施步骤按问题落地**：provider `Consultation` 新增 `steps`（与 `checks` 一一对应；旧客户端省略时保留旧步骤，显式 `[]` 才清空）；CLI `consultation get` 显示步骤原文、`adopt` 按方案 `## 处方` 编号步骤生成初始清单、新增 `consultation steps` 改写清单；Studio 采用方案时弹出可编辑实施清单、详情可编辑并勾选本单步骤；发 `provider/v0.1.5`、`cli/v0.1.3`、`studio/v0.1.5`。
- **新增两条方案并关联咨询**：`organization-management`（职责与交接）、`product-development`（可试用原型）上架到 provider，共 7 条方案；原型里的三条咨询已 adopt 到对应方案进入实施中（`drafts/solutions/` 留存 Markdown 与上架 JSON）。
- **studio 界面与表单参考原型改版**：主题对齐 Studio 原型（浅绿底与侧栏、白色描边圆角卡片、浅绿渐变横幅、绿色主按钮与深色轻提示），咨询 / 方案 / 实施三页补页头，咨询页筛选改为下划线标签；表单标签移到输入框上方，弹窗统一为圆角浅底卡片；咨询详情右上角新增删除（确认后从缓存移除并返回清单）；发 `studio/v0.1.4`。
- **咨询归属与团队协作**：provider `GET /consultations` 新增 `?owner=` / `?urgent=` 过滤，新建时 `owner` 留空按调用方身份补、反馈 `author` 由服务端按调用方身份回填；studio 登录后提问写入 `owner`、咨询页加「只看我的」、详情反馈显示反馈人；CLI 新增 `consultation` 子命令（`list` / `get` / `create` / `reply` / `adopt` / `check` / `deliver` / `feedback` / `delete`），依赖 `quanttide-consult` 0.1.3。发 `provider/v0.1.4`、`studio/v0.1.3`、`cli/v0.1.2`。
- **provider 新增 `consultations` 资源**：咨询单 CRUD（问题 / 期望 / 背景 / 四态状态 / 关联方案 / 实施勾选 / 交付 / 反馈），`?status=` 与 `?solution=` 过滤，单独落 `consultations.json`，写要认证并沿用 `ETag` / `If-Match`；API 网关补 5 条 consultations 路由；发 `provider/v0.1.3`。
- **studio 咨询与实施工作台**：导航三页（咨询 / 方案 / 实施），咨询页可提出问题、四态筛选、点卡片进详情；详情串起响应（采用方案开始实施 / 直接答复）、按方案验收标准逐步勾选、提交交付物、反馈效果（已解决 / 部分或未解决退回）；方案详情可从方案发起咨询；写回 provider `/consultations`，沿用 `ETag` / `If-Match` 与 412 冲突选择；发 `studio/v0.1.2`。

### Changed

- **网关透传查询参数**：阿里云 API 网关为 `/consultations` 列表补 `status` / `solution` / `owner` / `urgent`、为 `/solutions` 列表补 `parent` 的 QUERY 映射并重发 RELEASE；此前 MAPPING 模式丢弃查询串，线上过滤参数不生效。
- **cli 仓储改吃标准库 `http` feature**：`HttpSolutionRepository` 从 qtcloud-consult 的 CLI 库下沉进标准库（`quanttide-consult` 0.1.2），本仓 CLI 的 lib 保留符号路径与 `DEFAULT_PROVIDER_URL`，升 `0.1.1`（patch）；qtconsult-cli 不再直接依赖本包。
- **studio 手机编辑**：详情页字段与正文一键复制、中文本地化；正文改整屏编辑页（粘贴替换、导入 `.md`、清空、字数、未保存提醒）；保存按钮移到顶栏并本地存草稿；进详情读 `ETag`、保存带 `If-Match`，冲突弹窗选「载入最新 / 覆盖远端」。
- **provider 条件更新**：单条与写入响应带 `ETag`，`PUT` 支持 `If-Match`，对不上回 `412 precondition_failed`；CORS 放行 `If-Match` 并暴露 `ETag`。API 参考补「并发与版本」一节。

## [v0.1.0] - 2026-12-14

主仓首个正式版：provider、cli、lite、site、studio、tests、docs 七个 scope 全部形成正式发布，方案清单正本在 provider 数据面，lite / studio / cli 经同一份标准库契约读写。

- 各 scope 已发正式版：provider `0.1.1`、cli `0.1.0`、lite `0.1.4`、site `0.1.0`、studio `0.1.0`、tests `0.1.0`、docs `0.1.0`；版本与线上状态见 [STATUS.md](STATUS.md)。
- 文档站 `docs.consult.cloud.quanttide.com` 与方案台账 `studio.consult.cloud.quanttide.com` 上线；provider 数据面走 API 网关 `api.quanttide.com/qtcloud-consult`。

### Changed

- **studio 详情与编辑字段对齐、正文单独成区**：详情页与编辑表单统一按方案名 / 父方案 / 标题 / 摘要 / 正文排序；详情页 AppBar 改「方案详情」，基本信息与正文分两张描边卡片，正文区独立展示 Markdown；发 `studio/v0.1.0` 正式版
- **studio 方案详情改 Markdown 渲染并增加编辑表单**：正文改用 `flutter_markdown_plus` 渲染；详情右上角进编辑表单，可改方案名、父方案、标题、摘要与正文，保存经标准库 `update` 走 provider `PUT /solutions/{id}`；`ProviderService` 实现完整 `SolutionRepository`
- **studio 清理导航页头部**：方案页去掉重复的「方案」标题与说明，只留数量与刷新；实施页只留图标与「建设中」
- **studio 登录不再暴露账号系统冷启动 504**：登录页先 `GET /healthz` 预热；登录对 502/503/504/超时自动重试（1/2/3/5/8 秒）并提示「账号系统正在唤醒，请稍候…」，重试用完才提示「账号系统暂时不可用，请稍后重试」；401 等业务错误照实显示
- **网关：修 qtcloud-auth 路由超时**：token / register / sms / userinfo / password-change 的 `ServiceTimeout` 从 60ms 改回 60000ms，healthz 从 10000ms 改 30000ms，冷启动不再被网关立即断成 504
- **studio 增加「方案 / 实施」导航与响应式卡片**：宽屏侧边导航、窄屏底部导航；方案台账改为响应式卡片 + 详情（窄屏单列、宽屏多列），实施页先给空态占位
- **studio 修复打开页面 504**：CanvasKit 与回退字体不再连 `gstatic.com`；构建加 `--no-web-resources-cdn`，`web/flutter_bootstrap.js` 把 `fontFallbackBaseUrl` 指到站内 `/fonts/fallback/`，自托管 Roboto 与 Noto Sans SC 分片；发 `studio/v0.1.0-alpha.3`
- **lite 统一手机版顶栏与底栏**：参考 lite.class.quanttide.com，顶栏 appBar 居中标题 + 详情返回 + 右侧登录/头像，底栏白底蓝激活；卡片与登录样式对齐
- **lite 顶部改居中标题「量潮咨询」**：删掉页内大标题与说明文字；浏览器 title 保持「量潮咨询云Lite」
- **lite 标题改为「量潮咨询云Lite」**：页面标题与浏览器 title 同步
- **lite 方案页改为卡片+详情**：清单只显示标题与描述，点卡片进详情看 Markdown 正文并带返回
- **lite 改微信式底部双导航**：方案页公开看清单、不登录；「我的」页才走登录门，登录后显示账号卡与退出
- **lite 删掉手写 Markdown 解析器**：改用 `react-markdown` + `remark-gfm`，正文标题层级映射保持卡片内 h3–h6
- **lite 删掉仓内方案数据副本**：`src/lite/src/data/solutions.json` 移除，清单正本只在数据面；lite 与跨组件验收测试改用内联合成夹具
- **studio 接入标准库 `quanttide_consult` 0.1.0-alpha.2**：删本地 `Solution` 副本与 `ProviderException`，`Solution`、`SolutionQueryRepository` 与错误类型改用标准库；`ProviderService` 只实现只读查询 Port，台账经 SDK `list` 应用操作取数，HTTP 与响应失败收成 `RepositoryError` / `ApplicationError` 子类
- **cli 消费标准库 `serde` 与 `cli` feature（`quanttide-consult` 0.1.1）**：删私有报文 DTO 与 `solution.rs`，`HttpSolutionRepository` 直接收发 `Solution`；`SolutionCommand` / `execute` / 渲染 / 校验 / 退出码全部来自标准库，`main.rs` 只剩全局参数、凭据与仓库装配；发 `cli/v0.1.0`
- **cli 接入标准库 `quanttide-consult`**：删本地 `Solution` 副本、错误枚举与定位逻辑，模型与 `validate`、仓储 Port、`Target` / `resolve`、`RepositoryError` / `ApplicationError` 统一来自标准库；CLI 错误文案随标准库统一（`没有方案：…`、`方案不合规：…`）
- **HTTP 仓储提为公开库 API**：`qtcloud_consult::HttpSolutionRepository::new(base, token)` 实现 `SolutionRepository`，lib 名从 `qtcloud_consult_cli` 改成 `qtcloud_consult`，qtconsult 可直接依赖复用

### Added

- **docs 补全并同步当前实现**：新增 CLI 安装指南与跨组件验收测试开发指南；方案正文口径统一为困境 / 原因 / 处方 / 反馈，provider / lite / site 开发指南按当前实现更新；发 `docs/v0.1.0`
- **tests 新增双 CLI 输出对拍**：聚合检出下构建 `qtconsult`，同一份种子与操作序列对比两个 `solution` 命令行的输出与退出码，单仓检出跳过；发 `tests/v0.1.0`
- **新增 tests/ 跨组件验收测试**：lite 种子 → CLI `publish` → provider 存取 → CLI `list`，覆盖认证、校验、`parent` 过滤、整条替换、删除与重启后仍在；配 `tests/VERSION`、`tests/CHANGELOG.md` 与 `tests/v0.1.0-alpha.1` 标签。

### Changed

- **cli 命令重组为 `solution list / get / create / update / delete`**：与数据面五条路由一一对应，目标接受 id 或 name，`list` 加 `--parent` 过滤；删掉顶层 `list` 与 `publish`，不再读 lite 的 `solutions.json`（批量对表与 `--dry-run` 移除，初次导入逐条 `solution create`），`docs/api-references/cli.md` 重写；发 `cli/v0.1.0-beta.1`
- **lite `0.1.0-rc.4`**：依赖固定 `quanttide-auth` `0.1.1` 与 `react-quanttide-auth` `0.1.1`（正式版），撤掉 overrides
- **lite `0.1.0-rc.3`**：`quanttide-auth` 升 `0.1.1-alpha.1`（该包不再读 `VITE_` 前缀变量），产物里 `VITE_` 零命中；用 `overrides` 锁同一份，避免 `react-quanttide-auth` 嵌套装回旧版
- **lite 构建期变量去掉 `VITE_` 前缀**（仓库约定）：`QTCLOUD_CONSULT_PROVIDER_URL` / `QTCLOUD_AUTH_BASE_URL`，由 `vite.config.ts` 的 `injectEnv` 映射，正式构建缺项即失败——`0.1.0-rc.2`
- **清单正本移到数据面**：lite `0.1.0-rc.1` 改从 `GET /solutions` 取，`data/solutions.json` 退为种子；provider `0.1.0-alpha.4` 补 CORS（lite/studio 与服务不同源）
- site 与 studio 的 HTTPS 通了：`consult.cloud.quanttide.com`、`studio.consult.cloud.quanttide.com` 各签单域名证书（acme.sh + dns_ali，装了续期重绑钩子），`https_force` 已 apply，HTTP 301 跳 HTTPS

- **新增产品文档站**：`docs/` 补 `myst.yml`、`README.md` 与 `CHANGELOG.md`，按用户指南 / 开发指南 / 参考三路组织；新增 `deploy-docs.yml` 与 `manifests/terraform/docs.tf`，推 `docs/*` tag 构建 MyST 并部署到 `docs.consult.cloud.quanttide.com`

- studio 首发 `studio/v0.1.0-alpha.2` 部署成功（桶已上传）；但 `studio.consult.cloud.quanttide.com` 目前 http 502、https 未通，与 site 的 https 未通一并待查

- **`docs/` 按惯例补齐**：`docs/index.md` 作总览（指南 / 开发指南 / 参考三路），`docs/dev-guide/` 加总览与 cli、lite、studio、site 四页（provider 那页原有），`docs/user-guide/` 加命令行用法
- **cli 发版接上惯例**：新增 `.github/workflows/release-cli.yml`（版本门禁 → fmt/test/clippy → 五平台二进制 → GitHub Release 资产），README 补下载表；版本升 `0.1.0-alpha.4`

- **lite 与 studio 接入账号系统**（site 不接，按定位只做产品介绍）：lite 清单要登录才出（未登录只给登录卡，登录后顶部给账号与退出），依赖 `quanttide-auth` + `react-quanttide-auth`，身份云地址由 `VITE_QTCLOUD_AUTH_BASE_URL` 注入；studio 台账同样要登录（账号密码换令牌，请求带 Bearer，缺地址先给配置提示）。lite 发 `0.1.0-beta.5`、studio 发 `0.1.0-alpha.2`

- **接入账号系统**：provider `0.1.0-alpha.3` 起写操作要带 `Authorization: Bearer`，服务端回查身份云 `/userinfo`；读公开。错误口径 `token_revoked` / `token_expired` / `authorization_required`（401）、`auth_upstream_unavailable`（502 不放行）。身份云地址由 `QTCLOUD_CONSULT_API_BASE_URL` 派生成 `<base>/qtcloud-auth`
- **provider 接入 API 网关**：`api.quanttide.com/qtcloud-consult` 下七条路由（healthz、version、solutions 的读与增删改）已建并发布，回源到 FC 触发器；三层 curl 验过——无令牌写 401 业务 JSON、带令牌写 201、PUT 200、DELETE 200
- **cli 发 `0.1.0-alpha.3`**：默认数据面改走生产网关，`--provider` 可指本地；`publish` 从共享凭据文件按身份云地址取令牌

- **新增 `src/studio` 方案台账**（Flutter）：读 provider `GET /solutions`，列标题、子方案 parent 与摘要，点进详情看标识、摘要与 Markdown 正文；加载 / 错误重试 / 空态三态齐全，provider 地址经 `--dart-define=QTCLOUD_CONSULT_PROVIDER_URL` 注入。同步接入 `studio/*` 部署链路（analyze / test / 版本一致 → terraform 只 apply 站点资源 → Flutter Web 构建上传 OSS → 刷新 CDN `studio.consult.cloud.quanttide.com`）

- **新增 `src/cli` 命令行**（量潮咨询云命令行工具，Rust）：`list` 看数据面已上架方案，`publish` 把 lite 清单推到数据面（按 id 对表，新建 / 替换 / 跳过，重复跑无副作用，`--dry-run` 只算）；发 `cli/v0.1.0-alpha.1`
- **provider 发 `0.1.0-alpha.2`**：模型接入标准库的调整单独发一个 alpha；`deploy-provider.yml` 加版本门禁（tag ↔ `internal/version` ↔ CHANGELOG），回读改成等 `/version` 报出本次版本（原先只等 `/healthz`，FC 换镜像的排水期会读到旧版本）
- **数据上架 5 条**：用 CLI 把 lite 里定下来的五条方案（`vibe-working`、`vibe-coding`、`software-engineering` 与它的两个子方案）推到线上 provider，落桶 `qtcloud-consult-provider`

- **新增 src/site 产品站**：首屏定位「查得到、接得住、改得动」，清单三层（方向 / 方案 / 步骤）与看写两条路（Lite / Provider / 同一份契约）；骨架照 qtconsult 的 `src/site`，页面不请求 provider，具体方案留在 lite。同步接入 `site/*` 部署链路（质量门禁 → terraform 只 apply 站点资源 → 上传 OSS → 刷新 CDN `consult.cloud.quanttide.com`）

- **provider 接入标准库模型**：`Solution` 改为标准库 `quanttide-consult-toolkit` Go 包（`v0.1.0-beta.1`）的类型别名，字段变成 `id` / `name` / `parent` / `title` / `description` / `content`；去掉 `direction`、`status`、`summary`、`steps`、`source`、`sourceLabel` 与服务端 `createdAt`/`updatedAt`，`id` 改 UUID（客户端不给时服务端生成 v4），列表过滤从 `?direction=` 改为 `?parent=`，PUT 时 body 的 `id` 与路径不一致回 400，POST 同 id 回 409；校验直接调标准库的 `Validate`

- lite 上架清单收敛为 `vibe-working`、`vibe-coding`、`software-engineering` 三个父方案与 `software-engineering` 的两个子方案（问题收集、整理），其余方向暂不上架

- **补上 provider 的基础设施与发布路径**：新增 `manifests/terraform/`（数据桶 `qtcloud-consult-provider` 私有 + FC 函数 `qtcloud-consult-prod` + HTTP 触发器，状态键 `qtcloud-consult/provider.tfstate`）与 `.github/workflows/deploy-provider.yml`（质量门禁 → 镜像推 ACR → terraform 按 provider 资源 `-target` apply → 回读 `/healthz`、`/version`）；桶已按 terraform apply 建成，并实测 provider 以 `oss` 驱动读写成真对象

- provider 文档上移到仓根 `docs/`：用户指南、开发指南、API 参考按 scope 分文件
- lite 方案数据模型调整：`name` / `title` / `description` / `content`，正文合并为 Markdown；移除方向、状态与事实源字段
- lite 引入标准库 `quanttide-consult@0.1.0-alpha.1` 的 `Solution` 类型
- lite 方案数据改为子方案模型：`name` 取子方案唯一标识，新增 `parent` 指回父方案（`quanttide-consult@0.1.0-alpha.2`）
- 子方案命名统一为 `{parent}-{child}`，如 `devops-engineering-lifecycle-delivery`
- lite 方案数据补充 `id`（UUID），依赖升级到 `quanttide-consult@0.1.0-alpha.4`
- lite 代码与数据分离：方案数据移到 `src/lite/src/data/solutions.json`，`solutions.ts` 只留类型与读取入口
- 初始化：qtcloud-consult 仓骨架与 src/lite 解决方案清单
- src/lite 上架 DevOps 工程方案
