# site 开发指南

`src/site` 是产品站：把量潮咨询云讲成「解决方案的孵化容器」——首屏「让解决方案持续生长」，四步故事讲方案怎样从实践里长出来，最后收口到原则「只做容器」，入口指向 lite。

## 页面

- 首页依次是首屏、四步故事（问题诊断 → 实践验证 → 方案沉淀 → 复用迭代）、原则说明。
- 页面内容唯一来源是 `src/content.ts`；四步插画在 `components/StoryArt.tsx`；路由与站外链接在 `src/routes.ts`。
- 具体方案、正文与步骤不在这里重复，都留在 lite 与数据面。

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

## 发版

改 `package.json` 版本与 `src/site/CHANGELOG.md`，推 `site/v<版本>`；版本号、CHANGELOG 条目与 tag 三处一致。
