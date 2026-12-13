# lite 开发指南

`src/lite` 是方案清单站：Vite + React，单页，数据来自打包进构建的 `src/data/solutions.json`。

## 数据

- 清单在 `src/data/solutions.json`，类型 `Solution` 来自标准库 `quanttide-consult`（npm）
- `src/solutions.ts` 只做「读文件 + 导出类型」，页面不各自读数据
- 改清单 = 改 json + 重发 `lite/*` tag；lite 不调 provider，也不在构建时拉档案仓

## 登录门

- 根上包 `<AuthProvider>`（`react-quanttide-auth`），身份云地址由构建期 `VITE_QTCLOUD_AUTH_BASE_URL` 注入
- `components/LoginGate.tsx`：未登录只给登录卡，不放行半屏内容；登录后顶部给账号与退出
- 清单放在门内渲染；页头（产品名与一句话）留在门外

## 检查

```bash
npm test        # vitest：清单渲染 + 登录门
npm run lint    # eslint
npm run build   # tsc -b && vite build
```

## 发版

改 `package.json` 版本与 `src/lite/CHANGELOG.md`，推 `lite/v<版本>`；`deploy-lite.yml` 构建时从 `vars.QTCLOUD_AUTH_BASE_URL` 取身份云地址，上传桶 `qtcloud-consult-lite` 后刷新 CDN。
