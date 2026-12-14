# lite 开发指南

`src/lite` 是方案清单站：Vite + React，单页，数据来自打包进构建的 `src/data/solutions.json`。

## 数据

- 清单从 provider 取：`GET ${QTCLOUD_CONSULT_PROVIDER_URL}/solutions`（读接口公开，不带令牌）
- `src/solutions.ts` 只管取与校验：回包不是数组、或任一条过不了标准库 `isSolution`，就整页报错，不半截渲染
- `src/data/solutions.json` 是**种子**，不是运行数据：测试拿它当回包；数据面初次导入逐条 `qtcloud-consult solution create`
- 改一条方案 = 改数据面上的对象（`qtcloud-consult solution update`），不用重发 lite；lite 发版只跟界面与逻辑走

## 三态

`App.tsx` 的清单区按 `loading / ready / error` 三态渲染：加载中给提示，失败照实显示状态码或解析原因并给「重取」，清单为空时说「数据面上还没有方案」。

## 登录门

- 根上包 `<AuthProvider client={...}>`：`main.tsx` 用 `QTCLOUD_AUTH_BASE_URL` 显式构造 `AuthClient`，不依赖包内对 `VITE_` 前缀变量的默认读取
- `components/LoginGate.tsx`：未登录只给登录卡，不放行半屏内容；登录后顶部给账号与退出
- 清单放在门内渲染；页头（产品名与一句话）留在门外

## 构建期变量

不带 `VITE_` 前缀（仓库约定）：`vite.config.ts` 的 `injectEnv` 把进程环境映射进 `import.meta.env`，`requireBaseUrls` 在正式构建时拦住缺项——线上产物不会带着空地址或 localhost 兜底发出去。

| 变量 | 用途 |
|---|---|
| `QTCLOUD_CONSULT_PROVIDER_URL` | 数据面基址，如 `https://api.quanttide.com/qtcloud-consult` |
| `QTCLOUD_AUTH_BASE_URL` | 身份云基址，如 `https://api.quanttide.com/qtcloud-auth` |

本地 `npm run dev` 两个都要给，缺了页面会照实报「未配置」而不是白屏。

## 检查

```bash
npm test        # vitest：清单渲染 + 登录门
npm run lint    # eslint
npm run build   # tsc -b && vite build
```

## 发版

改 `package.json` 版本与 `src/lite/CHANGELOG.md`，推 `lite/v<版本>`；`deploy-lite.yml` 构建时从 `vars.QTCLOUD_AUTH_BASE_URL` 取身份云地址，上传桶 `qtcloud-consult-lite` 后刷新 CDN。
