# qtcloud-consult-site

量潮咨询云的产品站。React + TypeScript + Vite，骨架照 qtconsult 的 `src/site`。

定位：解决方案的孵化容器——方案在咨询实践中逐步形成，摆在一处，需要时检索得到，用过的新经验还能接着改回去。具体方案、正文与步骤不在这里重复，也不摆版本号。

## 开发

```bash
npm install
npm test        # vitest
npm run lint    # eslint
npm run build   # tsc -b && vite build
```

## 结构

```
src/
├── App.tsx               # 路由装配（/，未知回首页）
├── routes.ts             # 路由路径与站外连接（lite、github）
├── main.tsx              # 入口文件
├── App.css / index.css   # 样式
├── content.ts            # 四步故事与定位文案（页面唯一内容源）
├── components/
│   ├── Layout.tsx        # 站点外框（导航 + 内容区 + 页脚）
│   └── StoryArt.tsx      # 四步故事的 SVG 插图
└── pages/
    └── Home.tsx          # 首页（首屏 / 四步故事 / 只做容器）
```

## 数据源

页面不请求 provider，也没有构建期注入——清单内容的事实源是 Lite 与 provider 桶，站点只讲结构与入口。

## 发布

推送 `site/*` tag 触发 [deploy-site.yml](../../.github/workflows/deploy-site.yml)：lint + test → Terraform apply 站点资源 → 构建 → 上传 OSS 桶 `qtcloud-consult-site` → 刷新 CDN `consult.cloud.quanttide.com`。

tag 形如 `site/v0.1.0-alpha.1`，版本号写在 `package.json` 与 `CHANGELOG.md`，两处一致。首次部署只建桶 / CDN / DNS；证书绑定后再单独 apply `https_force`。

## 许可

随仓库 [Apache 2.0](../../LICENSE)。
