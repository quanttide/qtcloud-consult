# studio 开发指南

`src/studio` 是咨询工作台（Flutter Web）：登录后在上壳导航分「咨询 / 方案 / 实施」三页（宽屏 ≥840 侧边导航、窄屏底部导航）。咨询页读写 provider 的 `/consultations`，按四态筛选，可提出问题并点卡片进详情；方案页读写 `GET /solutions`，以响应式卡片列全部方案，点卡片进详情看标识、摘要与 Markdown 正文（`flutter_markdown_plus` 渲染），详情页右上角进编辑表单，整条保存方案名、父方案、标题、摘要与正文，底部可从该方案发起咨询；实施页读同一份咨询清单，只列已关联方案的条目，点卡片进详情继续实施。实施状态的四态为 `pending` / `in_progress` / `verifying` / `resolved`。方案模型、仓储 Port 与错误类型来自标准库 `quanttide_consult`，本仓只保留 provider 的 HTTP 实现。

## 结构

```
lib/
├── main.dart                 入口：读两个构建参数
├── app.dart                  外壳：地址缺 → 配置提示；未登录 → 登录页；登录后 → 导航外壳；仓库按令牌建一次
├── core/
│   ├── async_state.dart      异步四态 idle / loading / data / error
│   └── studio_routes.dart    页面跳转集中一处（方案详情 / 编辑 / 正文、咨询详情 / 提问）
├── state/
│   ├── async_controller.dart       列表 controller 基类
│   ├── session_controller.dart     登录态
│   ├── solutions_controller.dart   方案清单单一数据源
│   ├── consultations_controller.dart 咨询清单控制器：缓存、新建与修改回写
│   ├── solution_edit_controller.dart 编辑表单状态与保存流程
├── domain/
│   ├── consultation.dart       咨询单与反馈模型（含本单实施步骤）
│   ├── solution_steps.dart     从方案处方抽编号步骤（无编号退回验收标准）
│   └── consultation_flow.dart  咨询状态流转纯变换
├── data/
│   ├── consultation_repository.dart 咨询仓储 Port 与 HTTP 实现（含 ETag / If-Match）
│   └── markdown_file.dart          导入 .md 文本
├── auth/session.dart         身份云客户端：/oauth/token（password 模式）换令牌
├── screens/login_screen.dart 登录页
├── screens/home_screen.dart  导航外壳：宽屏侧边 / 窄屏底部，切咨询与方案与实施
├── screens/consultation_list_screen.dart 咨询页：四态筛选、提出问题与卡片进详情
├── screens/consultation_create_screen.dart 提出问题表单
├── screens/consultation_detail_screen.dart 咨询详情：响应 / 实施勾选 / 交付 / 反馈
├── screens/solution_list_screen.dart   方案页：响应式卡片，读 SolutionsController 缓存
├── screens/solution_detail_screen.dart 方案详情：基本信息与正文分区，Markdown 渲染、编辑入口与发起咨询
├── screens/solution_edit_screen.dart   编辑表单：分区布局，状态与保存在 SolutionEditController
├── screens/solution_content_edit_screen.dart 正文整屏编辑
├── screens/engagement_list_screen.dart 实施页：只列已关联方案的咨询，点进详情
├── ui/studio_theme.dart              原型同款主题：配色、卡片、按钮、表单、弹窗与轻提示
├── ui/common/async_body.dart         加载 / 错误 / 内容统一渲染
├── ui/common/studio_form_field.dart  标签在输入框上方的表单字段
├── ui/common/studio_dialog.dart      原型风格弹窗与遮罩
├── ui/common/studio_page.dart        页面标题、浅绿渐变横幅与页边距
├── ui/consultations/                 咨询状态徽标与操作弹窗
├── ui/solutions/                     表单规则、基本信息区、正文区、正文弹窗
├── widgets/section_card.dart         详情与编辑共用的分区卡片
└── services/
    ├── provider_service.dart         实现标准库 SolutionRepository 读写 Port
    └── draft_store.dart              本地草稿存取
```

## 构建参数

两个都必给，缺一个就停在配置提示，不静默白屏：

```bash
flutter run -d chrome \
  --dart-define=QTCLOUD_CONSULT_PROVIDER_URL=https://api.quanttide.com/qtcloud-consult \
  --dart-define=QTCLOUD_AUTH_BASE_URL=https://api.quanttide.com/qtcloud-auth
```

## 登录与账号系统冷启动

身份云（`qtcloud-auth`）冷启动时登录接口会回 502/503/504 或超时。Studio 的处理：

- 登录页 `initState` 先发 `GET /qtcloud-auth/healthz` 预热，把冷启动挡在用户提交之前（尽力而为，失败不弹错）；
- `AuthClient.login` 对 502/503/504/429、超时与网络错误自动重试，延时序列 1 / 2 / 3 / 5 / 8 秒，重试期间界面显示「账号系统正在唤醒，请稍候…」；
- 重试用完才报「账号系统暂时不可用，请稍后重试」，不把状态码露给用户；401 等业务错误仍照实显示服务端说法。

## 编辑方案

详情页右上角「编辑方案」进 `SolutionEditScreen`。详情与编辑共用 `SectionCard` 分区，字段顺序一致：方案名、父方案、标题、摘要、正文；详情页 AppBar 是「方案详情」，基本信息与正文各在一张描边卡片里，正文区单独渲染 Markdown。保存调用标准库 `update(repository, id, solution)`（先整条校验），由 `ProviderService.update` 发 `PUT /solutions/{id}` 并带 `Authorization: Bearer`；成功回到详情并刷新台账清单，失败把应用层错误文案留在表单里。`ProviderService` 实现完整 `SolutionRepository`，`create` / `update` / `delete` 分别对 `POST /solutions`、`PUT /solutions/{id}`、`DELETE /solutions/{id}`。

## 界面与表单

界面视觉与表单参考 Studio 原型（`prototype-studio.html`）：浅绿页面底 `#F7FAF6`、侧栏 `#EFF4EE`、白色描边圆角卡片、浅绿渐变横幅、主色 `#126C50`、深色轻提示；主题集中在 `lib/ui/studio_theme.dart`。表单字段统一用 `StudioFormField` 把标签放在输入框上方；弹窗统一走 `StudioDialog` / `showStudioDialog`（圆角 19 浅底、右上角关闭、内容可滚动、底部右侧动作区）。

## 咨询与实施

咨询单在 provider 是独立资源 `/consultations`（见 `docs/api-references/provider.md`），Studio 用 `HttpConsultationRepository` 读写：`list` / `get` / `create` / `update` / `delete`，写请求带 `Authorization: Bearer`。

- 咨询页：四态筛选，并可按当前登录身份筛「只看我的」；「提出问题」进 `ConsultationCreateScreen`，提交 `POST /consultations`（可带意向方案与 `owner` 登录身份名），成功后插进本地清单并进详情。登录态 `SessionController` 保存令牌与登录时的用户名，供提问归属与筛选使用。
- 详情：待响应时可选一份方案「采用方案并开始实施」——弹窗先按方案 `## 处方` 编号步骤生成可编辑的实施清单（没有编号步骤时退回 `## 反馈` 验收标准），确认后进入 `in_progress`、写 `solution`、`steps` 与等长 `checks`；也可「直接答复」（写 `reply` 与 `delivery`，进入 `verifying`，清空步骤与勾选）。实施中逐个勾选本单步骤，全部勾完可「提交交付物」进入 `verifying`；实施中也可「编辑实施清单」，勾选按位置保留。待验证可「反馈效果」，`resolved` 进入 `resolved`，`partial` / `unresolved` 退回 `pending` 并保留下方案、步骤与勾选。
- 状态变换是纯函数，收在 `lib/domain/consultation_flow.dart`；界面只负责弹窗与调用。
- 条件更新：进详情先 `GET /consultations/{id}` 记住 ETag，保存 `PUT /consultations/{id}` 带 `If-Match`；412 提示「载入最新 / 覆盖远端」，不静默覆盖。
- 实施页卡片点进同一详情页继续勾选与交付；步骤优先取咨询单自己的 `steps`，旧数据没有 `steps` 时退回方案步骤（`## 处方` 编号步骤，没有则 `## 反馈` 验收标准）。
- 反馈条目带 `author`：界面上不填，服务端按调用方身份回填，详情页反馈卡片标题显示反馈人。
- 删除：咨询详情右上角「删除」先确认，成功后调 `ConsultationsController.delete`（`DELETE /consultations/{id}` 并从缓存移除）并返回上一页；任何状态都可删。
- 方案详情底部的「用此方案发起咨询」打开提问表单并预选该方案；提交后同样进详情。

## 检查

```bash
flutter analyze
flutter test
flutter build web --release --no-web-resources-cdn
```

`--no-web-resources-cdn` 让 CanvasKit 打进 `build/web/canvaskit/`；回退字体在 `web/fonts/fallback/` 自托管，`web/flutter_bootstrap.js` 把 `fontFallbackBaseUrl` 指向站内。部署版不能依赖 `gstatic.com`：国内直连会失败（常见 504），页面缺字或一直等。升级 Flutter 后按引擎 `font_fallback_data.dart` 对齐分片路径。

## 发版

改 `pubspec.yaml` 的 `version`、`src/studio/CHANGELOG.md` 加 `## [<版本>]` 一节，推 `studio/v<版本>`。`deploy-studio.yml` 先跑 analyze / test 与版本门禁，再 `-target` apply studio 的桶与 CDN、构建 web、上传桶、刷新 CDN。
