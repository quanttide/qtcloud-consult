# qtcloud-consult-studio

量潮咨询云 Studio：咨询团队的**方案台账**。Flutter 客户端，方案模型与仓储 Port 接入标准库 `quanttide_consult`，读 provider 的 `GET /solutions`，以响应式卡片列出全部方案，点卡片进详情看标识、摘要与 Markdown 正文。详情页每个字段与正文都可一键复制（不依赖长按选区），右上角可进编辑表单，整条保存方案名、父方案、标题、摘要与正文。导航栏分「方案」与「实施」：宽屏走侧边导航，窄屏走底部导航；实施页当前只留图标与「建设中」。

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
│   └── studio_routes.dart          页面跳转集中一处（详情 / 编辑 / 正文）
├── state/
│   ├── async_controller.dart       列表 controller 基类：首次加载与重试
│   ├── session_controller.dart     登录态：令牌与是否已登录
│   ├── solutions_controller.dart   方案清单单一数据源：缓存与单条替换
│   ├── solution_edit_controller.dart 编辑表单状态：脏判断、草稿、保存与冲突
│   └── engagements_controller.dart 实施清单（接空仓储，预留）
├── domain/
│   └── engagement.dart             咨询问题与反馈模型（预留）
├── data/
│   ├── engagement_repository.dart  实施仓储端口与空实现（预留）
│   └── markdown_file.dart          导入 .md 文本
├── services/
│   ├── provider_service.dart       实现标准库 SolutionRepository Port（读 + 写，带 ETag / If-Match）
│   └── draft_store.dart            编辑表单本地草稿存取
├── ui/
│   ├── common/async_body.dart      加载 / 错误 / 内容统一渲染
│   └── solutions/                  表单规则、基本信息区、正文区、正文编辑弹窗
├── widgets/section_card.dart       详情与编辑共用的分区卡片
└── screens/
    ├── home_screen.dart            导航：宽屏侧边 / 窄屏底部，切方案与实施
    ├── solution_list_screen.dart   方案台账：响应式卡片 + 加载 / 错误重试 / 空态
    ├── solution_detail_screen.dart 方案详情：基本信息与正文分区、Markdown 渲染、字段一键复制、编辑入口
    ├── solution_edit_screen.dart   编辑表单：分区布局 + 顶栏保存、草稿恢复、冲突弹窗
    ├── solution_content_edit_screen.dart 正文整屏编辑：粘贴替换、导入 .md、清空、字数
    └── engagement_list_screen.dart 实施页：空仓储时「建设中」，有数据后按问题卡片列出
```

## 发布

推送 `studio/*` tag 触发 [deploy-studio.yml](../../.github/workflows/deploy-studio.yml)：质量门禁（analyze / test）→ Terraform apply 站点资源 → `flutter build web` → 上传 OSS 桶 `qtcloud-consult-studio` → 刷新 CDN `studio.consult.cloud.quanttide.com`。

provider 地址走仓库变量 `QTCLOUD_CONSULT_PROVIDER_URL`，构建时 `--dart-define` 注入；未设时部署版显示配置提示。首次部署只建桶 / CDN / DNS；证书绑定后再单独 apply `https_force`。

## 许可

随仓库 [Apache 2.0](../../LICENSE)。
