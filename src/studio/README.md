# qtcloud-consult-studio

量潮咨询云 Studio：咨询团队的工作台。Flutter 客户端，视觉与表单参考 Studio 原型（浅绿底、白色描边圆角卡片、绿色主按钮、标签在输入框上方的表单与圆角弹窗），导航分「咨询 / 方案 / 实施」三页（宽屏侧边导航、窄屏底部导航）：咨询页读写 provider 的 `/consultations`，按四态（待响应 / 实施中 / 待验证 / 已解决）筛选列出咨询单，可「提出问题」并点卡片进详情；详情里待响应可选用已有方案开始实施或直接答复：采用方案时弹出可编辑的本单实施清单（默认取方案正文 `## 处方` 的编号步骤，没有编号步骤时退回 `## 反馈` 验收标准），实施中按本单步骤逐步勾选、可随时编辑清单、提交交付物，待验证可反馈效果（已解决 / 部分解决 / 未解决），部分或未解决退回待响应；详情右上角可删除咨询（确认后移除并返回清单）。方案页读写 `GET /solutions`，以响应式卡片列出全部方案，点卡片进详情看标识、摘要与 Markdown 正文，每个字段与正文都可一键复制（不依赖长按选区），右上角可进编辑表单，整条保存方案名、父方案、标题、摘要与正文，详情底部可用该方案发起咨询；实施页读同一份咨询清单，只列已关联方案的条目，看状态、实施步骤勾选进度与交付物，点卡片进详情继续实施。

咨询写入走 provider 的条件更新：进详情先 `GET /consultations/{id}` 记住 ETag，保存 `PUT /consultations/{id}` 带 `If-Match`；别人先改过会回 412，界面给出「载入最新 / 覆盖远端」选择，不静默覆盖。

手机编辑：正文不进表单滚动区，点「编辑正文」进整屏编辑页——支持粘贴替换、从 `.md` 文件导入、清空与字数统计，退出前提醒未保存；保存按钮在顶栏，键盘抬起也点得到；改动随手存本地草稿，下次打开可恢复。保存走 provider 的条件更新（`If-Match` 带进详情时读到的 `ETag`），别人先改过会回 412，界面给出「载入最新 / 覆盖远端」选择，不静默覆盖。

接入账号系统：台账要登录才出——先账号密码换令牌，登录后看清单，请求带 `Authorization: Bearer`。登录页打开先 `GET /healthz` 预热账号系统；登录遇冷启动的 502/503/504/超时自动重试，界面提示「账号系统正在唤醒，请稍候…」，不把 504 露给用户。

## 运行

```bash
flutter pub get
flutter run -d chrome \
  --dart-define=QTCLOUD_CONSULT_PROVIDER_URL=http://localhost:8080 \
  --dart-define=QTCLOUD_AUTH_BASE_URL=http://localhost:8081/qtcloud-auth
```

缺 `QTCLOUD_CONSULT_PROVIDER_URL` 或 `QTCLOUD_AUTH_BASE_URL` 时页面提示怎么配，不静默白屏。

## 检查

```bash
flutter analyze
flutter test
flutter build web --release --no-web-resources-cdn
```

## 结构

```
lib/
├── main.dart                       入口：读构建参数，起 StudioApp
├── app.dart                        外壳：地址齐了先登录，登录后进导航；仓库按令牌建一次
├── core/
│   ├── async_state.dart            异步四态：idle / loading / data / error
│   └── studio_routes.dart          页面跳转集中一处（方案详情 / 编辑 / 正文、咨询详情 / 提问）
├── state/
│   ├── async_controller.dart       列表 controller 基类：首次加载与重试
│   ├── session_controller.dart     登录态：令牌、身份名与是否已登录
│   ├── solutions_controller.dart   方案清单单一数据源：缓存与单条替换
│   ├── consultations_controller.dart 咨询清单控制器：咨询页、详情与实施页共用，新建与修改回写缓存
│   ├── solution_edit_controller.dart 编辑表单状态：脏判断、草稿、保存与冲突
├── domain/
│   ├── consultation.dart           咨询单与反馈模型（对齐 provider，含本单实施步骤）
│   ├── solution_steps.dart         从方案处方抽编号步骤（无编号退回验收标准）
│   └── consultation_flow.dart      咨询状态流转纯变换：采用方案、勾选、改写清单、答复、交付、反馈
├── data/
│   ├── consultation_repository.dart 咨询仓储 Port 与 HTTP 实现
│   └── markdown_file.dart          导入 .md 文本
├── services/
│   ├── provider_service.dart       实现标准库 SolutionRepository Port（读 + 写，带 ETag / If-Match）
│   └── draft_store.dart            编辑表单本地草稿存取
├── ui/
│   ├── studio_theme.dart           原型同款主题：配色、卡片、按钮、表单、弹窗、轻提示
│   ├── common/async_body.dart      加载 / 错误 / 内容统一渲染
│   ├── common/studio_form_field.dart 标签在输入框上方的表单字段
│   ├── common/studio_dialog.dart   原型风格弹窗与遮罩
│   ├── common/studio_page.dart     页面标题、浅绿渐变横幅与页边距
│   └── consultations/              咨询状态徽标与操作弹窗（实施清单 / 答复 / 交付 / 反馈）
│   └── solutions/                  表单规则、基本信息区、正文区、正文编辑弹窗
├── widgets/section_card.dart       详情与编辑共用的分区卡片
└── screens/
    ├── home_screen.dart            导航：宽屏侧边 / 窄屏底部，切咨询 / 方案 / 实施
    ├── consultation_list_screen.dart 咨询页：四态筛选、提出问题、卡片进详情
    ├── consultation_create_screen.dart 提出问题表单：问题 / 期望 / 背景 / 阻塞 / 意向方案
    ├── consultation_detail_screen.dart 咨询详情：响应 / 实施清单编辑与勾选 / 交付 / 反馈，条件保存与冲突处理
    ├── solution_list_screen.dart   方案页：响应式卡片 + 加载 / 错误重试 / 空态
    ├── solution_detail_screen.dart 方案详情：基本信息与正文分区、Markdown 渲染、字段一键复制、编辑入口、发起咨询
    ├── solution_edit_screen.dart   编辑表单：分区布局 + 顶栏保存、草稿恢复、冲突弹窗
    ├── solution_content_edit_screen.dart 正文整屏编辑：粘贴替换、导入 .md、清空、字数
    └── engagement_list_screen.dart 实施页：已关联方案的咨询，状态 / 勾选进度 / 交付，点进详情
```

## 发布

推送 `studio/*` tag 触发 [deploy-studio.yml](../../.github/workflows/deploy-studio.yml)：质量门禁（analyze / test）→ Terraform apply 站点资源 → `flutter build web` → 上传 OSS 桶 `qtcloud-consult-studio` → 刷新 CDN `studio.consult.cloud.quanttide.com`。

provider 地址走仓库变量 `QTCLOUD_CONSULT_PROVIDER_URL`，构建时 `--dart-define` 注入；未设时部署版显示配置提示。首次部署只建桶 / CDN / DNS；证书绑定后再单独 apply `https_force`。

## 许可

随仓库 [Apache 2.0](../../LICENSE)。
