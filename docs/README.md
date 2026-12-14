# 产品文档

qtcloud-consult 的文档源文件，用 MyST Markdown 写，发布到 [docs.consult.cloud.quanttide.com](https://docs.consult.cloud.quanttide.com)。

## 目录

- `index.md` — 文档总览，按用户指南、开发指南、参考三路分。
- `user-guide/` — 给用的人：安装与使用、方案上线指南。
- `dev-guide/` — 给改的人：五个组件与跨组件验收测试、字段口径与认证分界。
- `api-references/` — 给查签名的人：provider 路由与命令行用法。

## 导航

站点按 `myst.yml` 的 `toc` 渲染。新增或改名文档时，`toc` 与 `index.md` 的入口列表同批更新。

## 本地预览

```bash
cd docs
myst start
```

## 发布

推 `docs/v<版本>` 标签触发 [deploy-docs.yml](../.github/workflows/deploy-docs.yml)：构建 MyST HTML → terraform 只 apply docs 资源（桶、CDN、DNS）→ 上传 OSS → 刷新 CDN。
