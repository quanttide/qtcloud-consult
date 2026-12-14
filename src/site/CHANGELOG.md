# CHANGELOG

## [0.1.0] - 2026-12-14

### Changed

- 首页按概念稿重做：深色紫调风格，首屏「让解决方案持续生长」、四步故事（问题诊断 / 实践验证 / 方案沉淀 / 复用迭代）与「只做容器」原则，配四张 SVG 插图

## [0.1.0-alpha.1] - 2026-12-14

### Added

- 初始化 `src/site` 产品站：首屏定位「查得到、接得住、改得动」，清单三层（方向 / 方案 / 步骤）与看写两条路（Lite / Provider / 同一份契约）；骨架照 qtconsult 的 `src/site`，React + TypeScript + Vite
- 页面不请求 provider、不做构建期注入；具体方案留在 Lite
- 发布链路：`site/*` tag → `.github/workflows/deploy-site.yml`（质量门禁 → Terraform apply 桶 / CDN / DNS → 构建上传 OSS → 刷新 CDN），域名 `consult.cloud.quanttide.com`
- `manifests/terraform/site.tf`：站点桶 `qtcloud-consult-site`、CDN 私有回源与根路径改写、DNS CNAME；强制 HTTPS 待证书绑定后单独 apply
