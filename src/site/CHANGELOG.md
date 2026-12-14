# CHANGELOG

## [Unreleased]

### Changed

- 首页按宣传册《量潮咨询云》定位精简并落到具体场景：首屏改为「咨询方案，摆在一个清单上」，删掉看写两条路，只留清单三层、一个「团队执行力不够」的示例与 Lite 入口

## [0.1.0-alpha.1] - 2026-12-14

### Added

- 初始化 `src/site` 产品站：首屏定位「查得到、接得住、改得动」，清单三层（方向 / 方案 / 步骤）与看写两条路（Lite / Provider / 同一份契约）；骨架照 qtconsult 的 `src/site`，React + TypeScript + Vite
- 页面不请求 provider、不做构建期注入；具体方案留在 Lite
- 发布链路：`site/*` tag → `.github/workflows/deploy-site.yml`（质量门禁 → Terraform apply 桶 / CDN / DNS → 构建上传 OSS → 刷新 CDN），域名 `consult.cloud.quanttide.com`
- `manifests/terraform/site.tf`：站点桶 `qtcloud-consult-site`、CDN 私有回源与根路径改写、DNS CNAME；强制 HTTPS 待证书绑定后单独 apply
