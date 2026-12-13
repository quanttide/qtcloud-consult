# site 开发指南

`src/site` 是产品站：讲清单的三层结构（方向 → 方案 → 步骤）与看写两条路（lite 看、provider 存），入口指向 lite。

## 定位

- **只做介绍**：不请求 provider，不列具体方案，具体方案留在 lite
- **不接登录**：这一页是给还没进来的人看的，未登录看得出这是什么、下一步点哪
- 页面内容改动随 `site/v<版本>` 发版；`deploy-site.yml` 负责建桶 / CDN / DNS 并上传

## 检查

```bash
npm test
npm run lint
npm run build
```
