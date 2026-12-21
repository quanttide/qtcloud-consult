# CHANGELOG

## [0.1.5] - 2026-12-21

- 实施步骤按问题落地：咨询单新增 `steps`；采用方案时弹出可编辑的本单实施清单（默认取方案 `## 处方` 编号步骤，没有编号步骤时退回 `## 反馈` 验收标准），确认后写入 `steps` 与等长 `checks`。
- 咨询详情显示并勾选本单实施步骤；实施中可「编辑实施清单」，勾选按位置保留，新增步骤补未勾、缩短截断；实施页进度改按本单步骤统计。

## [0.1.4] - 2026-12-21

- 界面风格参考 Studio 原型统一：浅绿底色与侧栏、白色描边圆角卡片、浅绿渐变横幅、绿色主按钮与深色轻提示；咨询 / 方案 / 实施三页补页面标题与说明，咨询页筛选改为底部下划线标签。
- 表单对齐原型：字段标签移到输入框上方，输入框、下拉框与弹窗统一样式（圆角 19 的浅底弹窗、右上角关闭、可滚动内容与右侧动作区）；登录、提出问题、方案编辑与所有确认弹窗一起收敛到共享组件。
- 咨询详情新增「删除」：请求删除前确认，成功后从清单缓存移除并返回上一页；未解决 / 已解决等状态均可删。

## [0.1.3] - 2026-12-21

- 登录态记下登录用户名：提问时写入咨询单 `owner`，咨询页新增「只看我的」筛选。
- 反馈条目补 `author`，详情页反馈卡片标题显示反馈人（服务端回填）。

## [0.1.2] - 2026-12-21

咨询与实施工作台：

- 导航改为「咨询 / 方案 / 实施」三页，默认落在方案页；咨询页列为四态筛选的咨询单，可「提出问题」、点卡片进详情。
- 咨询详情串起四态写操作：待响应可选方案「采用方案并开始实施」或「直接答复」，实施中按关联方案的验收标准（`Solution.criteria`）逐步勾选、提交交付物，待验证可反馈效果（已解决 / 部分解决 / 未解决），部分或未解决退回待响应。
- 咨询写入接 provider `/consultations` 全套读写（`GET / POST / PUT / DELETE`），写请求带 `Authorization: Bearer`；进详情先 `GET /consultations/{id}` 记住 `ETag`，保存带 `If-Match`，412 给「载入最新 / 覆盖远端」。
- 方案详情底部「用此方案发起咨询」，提问表单可带意向方案；实施页显示验收勾选进度与进度条，点卡片进同一详情页继续实施。
- 咨询状态流转收在 `lib/domain/consultation_flow.dart`，新增详情 / 提问页与回应、交付、反馈弹窗，并补状态流转、页面与仓储单测。

## [0.1.1] - 2026-12-15

手机编辑体验：

- 详情页字段与正文可一键复制（剪贴板直写，不依赖 Flutter 自绘选区）；接中文本地化，长按选区菜单变中文。
- 正文改走独立整屏编辑页：粘贴替换（预览确认）、从 `.md` 文件导入、清空、字数统计、退出前未保存提醒。
- 编辑表单保存按钮移到顶栏，键盘抬起也点得到；改动随手存本地草稿，再进表单可恢复或丢弃。
- 条件更新：进详情时读 `ETag`，保存带 `If-Match`；别人先改过回 412，弹窗给「载入最新 / 覆盖远端」，不静默覆盖。

## [0.1.0] - 2026-12-14

首个正式版：方案 / 实施双导航、响应式方案卡片与详情、Markdown 渲染与完整编辑表单、登录冷启动预热与重试、站内自托管 CanvasKit 与回退字体。累积变更见下方 alpha 各节。

## [0.1.0-beta.1] - 2026-12-14

首个 beta：方案 / 实施双导航、响应式方案卡片与详情、Markdown 渲染与完整编辑表单、登录冷启动预热与重试、站内自托管 CanvasKit 与回退字体。累积变更见下方 alpha 各节。

## [0.1.0-alpha.6]

- 详情页与编辑表单字段对齐为同一序：方案名、父方案、标题、摘要、正文；详情页 AppBar 改「方案详情」，分「基本信息」与「正文」两张分区卡片，正文单独成区。

## [0.1.0-alpha.5]

- 登录不再把账号系统冷启动的 504 直接露给用户：登录页打开先 `GET /healthz` 预热；登录遇 502/503/504/超时自动重试并提示「账号系统正在唤醒，请稍候…」，重试用完才提示「账号系统暂时不可用，请稍后重试」。
- 方案页去掉重复的「方案」标题与说明，只留数量与刷新；实施页只留图标与「建设中」。
- 方案详情改用 `flutter_markdown_plus` 渲染 Markdown 正文。
- 方案详情新增编辑入口与编辑表单，支持方案名、父方案、标题、摘要、正文完整编辑；保存经标准库 `update` 走 provider `PUT /solutions/{id}`，`ProviderService` 实现完整 `SolutionRepository`。

## [0.1.0-alpha.4]

- 增加导航栏，分「方案」与「实施」两个；宽屏侧边导航、窄屏底部导航。
- 方案台账改为响应式卡片 + 详情：窄屏单列、宽屏多列，点卡片进详情；实施页先给空态占位。

## [0.1.0-alpha.3]

- 接入标准库 `quanttide_consult` 0.1.0（依赖走 `hosted: https://pub.dev`，国内镜像尚未同步）：`Solution`、`SolutionQueryRepository` 与 `RepositoryError` / `ApplicationError` 改用标准库；删本地 `Solution` 副本与 `ProviderException`，`ProviderService` 只实现只读查询 Port，台账走 SDK `list` 应用操作。
- 修复打开页面 504：CanvasKit 与回退字体不再连 `www.gstatic.com` / `fonts.gstatic.com`。构建加 `--no-web-resources-cdn` 用站内 `canvaskit/`；`web/flutter_bootstrap.js` 把 `fontFallbackBaseUrl` 指向 `/fonts/fallback/`，按 Flutter 3.44.9 引擎分片清单自托管 Roboto 与 Noto Sans SC。

## [0.1.0-alpha.2]

- 接入账号系统：台账要登录才出。未登录先给登录页（账号密码换令牌），登录后进方案台账，请求带 `Authorization: Bearer`。
- 身份云地址由构建期 `QTCLOUD_AUTH_BASE_URL` 注入；缺 provider 或身份云地址都先给配置提示，不静默白屏。
- 登录失败照实显示服务端说法（`error_description` / `error`），不吞成「请重试」。

## [0.1.0-alpha.1] - 2026-12-14

### Added

- 初始化 Flutter Studio：方案台账读 provider `GET /solutions`，列标题、子方案 parent 与摘要；点进详情看标识、摘要与 Markdown 正文
- 加载、错误重试、空态三态齐全；provider 地址经 `--dart-define=QTCLOUD_CONSULT_PROVIDER_URL` 注入，缺配置给提示
- 发布链路：`studio/*` tag → `.github/workflows/deploy-studio.yml`（analyze / test → Terraform apply 桶 / CDN / DNS → Flutter Web 构建上传 OSS → 刷新 CDN），域名 `studio.consult.cloud.quanttide.com`
