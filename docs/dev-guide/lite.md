# lite 开发指南

`src/lite` 是方案清单站：Vite + React，单页，运行时从 provider 取清单。

## 数据

- 清单从 provider 取：`GET ${QTCLOUD_CONSULT_PROVIDER_URL}/solutions`（读接口公开，不带令牌）
- `src/solutions.ts` 只管取与校验：回包不是数组、或任一条过不了标准库 `isSolution`，就整页报错，不半截渲染
- 本端不存方案数据：清单正本在数据面，测试用内联的虚构夹具，不抄数据面
- 改一条方案 = 改数据面上的对象（`qtcloud-consult solution update`），不用重发 lite；lite 发版只跟界面与逻辑走

## 三态

`App.tsx` 的清单区按 `loading / ready / error` 三态渲染：加载中给提示，失败照实显示状态码或解析原因并给「重取」，清单为空时说「数据面上还没有方案」。

## 顶部与底部导航

- 顶部栏居中标题「量潮咨询」，详情页左侧返回，右侧进「我的」
- 微信式底部双导航：**方案**与**我的**
- **方案**不登录：直接渲染清单区（`GET /solutions` 读公开），卡片点开进 Markdown 详情
- **我的**才登录：`components/LoginGate.tsx` 未登录只给登录表单，登录后给账号卡与退出
- 根上包 `<AuthProvider client={...}>`：`main.tsx` 用 `QTCLOUD_AUTH_BASE_URL` 显式构造 `AuthClient`，不依赖包内对 `VITE_` 前缀变量的默认读取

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
