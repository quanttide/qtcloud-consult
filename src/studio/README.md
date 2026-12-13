# qtcloud-consult-studio

量潮咨询云 Studio：咨询团队的**方案台账**。Flutter 客户端，读 provider 的 `GET /solutions`，按标题列出全部方案，点进一条看标识、摘要与 Markdown 正文。

首版只读：provider 的写操作要身份云 Bearer，登录与编辑入口待接；这一版先把“看得全”做出来。

## 运行

```bash
flutter pub get
flutter run -d chrome \
  --dart-define=QTCLOUD_CONSULT_PROVIDER_URL=http://localhost:8080
```

缺 `QTCLOUD_CONSULT_PROVIDER_URL` 时页面提示怎么配，不静默白屏。

## 检查

```bash
flutter analyze
flutter test
flutter build web --release
```

## 结构

```
lib/
├── main.dart                       入口：读构建参数，起 StudioApp
├── app.dart                        外壳：地址齐了进台账，缺了给配置提示
├── models/solution.dart            provider 的 Solution 契约
├── services/provider_service.dart  GET /solutions 与统一错误体
└── screens/
    ├── solution_list_screen.dart   台账：加载 / 错误重试 / 空态 / 点进详情
    └── solution_detail_screen.dart 详情：标识、摘要与正文
```

## 发布

推送 `studio/*` tag 触发 [deploy-studio.yml](../../.github/workflows/deploy-studio.yml)：质量门禁（analyze / test）→ Terraform apply 站点资源 → `flutter build web` → 上传 OSS 桶 `qtcloud-consult-studio` → 刷新 CDN `studio.consult.cloud.quanttide.com`。

provider 地址走仓库变量 `QTCLOUD_CONSULT_PROVIDER_URL`，构建时 `--dart-define` 注入；未设时部署版显示配置提示。首次部署只建桶 / CDN / DNS；证书绑定后再单独 apply `https_force`。

## 许可

随仓库 [Apache 2.0](../../LICENSE)。
