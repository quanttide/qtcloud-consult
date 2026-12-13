# CHANGELOG

## [0.1.0-alpha.1] - 2026-12-14

### Added

- 初始化 Flutter Studio：方案台账读 provider `GET /solutions`，列标题、子方案 parent 与摘要；点进详情看标识、摘要与 Markdown 正文
- 加载、错误重试、空态三态齐全；provider 地址经 `--dart-define=QTCLOUD_CONSULT_PROVIDER_URL` 注入，缺配置给提示
- 发布链路：`studio/*` tag → `.github/workflows/deploy-studio.yml`（analyze / test → Terraform apply 桶 / CDN / DNS → Flutter Web 构建上传 OSS → 刷新 CDN），域名 `studio.consult.cloud.quanttide.com`
