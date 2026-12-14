# studio 开发指南

`src/studio` 是方案台账（Flutter Web）：登录后读 provider 的 `GET /solutions`，按标题列全部方案，点进一条看标识、摘要与 Markdown 正文。方案模型、仓储 Port 与错误类型来自标准库 `quanttide_consult`，本仓只保留 provider 的 HTTP 实现。

## 结构

```
lib/
├── main.dart                 入口：读两个构建参数
├── app.dart                  外壳：地址缺 → 配置提示；未登录 → 登录页；登录后 → 台账
├── auth/session.dart         身份云客户端：/oauth/token（password 模式）换令牌
├── screens/login_screen.dart 登录页
├── screens/solution_list_screen.dart
├── screens/solution_detail_screen.dart
└── services/provider_service.dart  实现标准库 SolutionQueryRepository 只读 Port
```

## 构建参数

两个都必给，缺一个就停在配置提示，不静默白屏：

```bash
flutter run -d chrome \
  --dart-define=QTCLOUD_CONSULT_PROVIDER_URL=https://api.quanttide.com/qtcloud-consult \
  --dart-define=QTCLOUD_AUTH_BASE_URL=https://api.quanttide.com/qtcloud-auth
```

## 检查

```bash
flutter analyze
flutter test
flutter build web --release --no-web-resources-cdn
```

`--no-web-resources-cdn` 让 CanvasKit 打进 `build/web/canvaskit/`；回退字体在 `web/fonts/fallback/` 自托管，`web/flutter_bootstrap.js` 把 `fontFallbackBaseUrl` 指向站内。部署版不能依赖 `gstatic.com`：国内直连会失败（常见 504），页面缺字或一直等。升级 Flutter 后按引擎 `font_fallback_data.dart` 对齐分片路径。

## 发版

改 `pubspec.yaml` 的 `version`、`src/studio/CHANGELOG.md` 加 `## [<版本>]` 一节，推 `studio/v<版本>`。`deploy-studio.yml` 先跑 analyze / test 与版本门禁，再 `-target` apply studio 的桶与 CDN、构建 web、上传桶、刷新 CDN。
