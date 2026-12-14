# CHANGELOG

所有显著变更都将记录在此文件中。

格式基于 [Keep a Changelog](https://keepachangelog.com/zh-CN/1.0.0/)。

---

## [Unreleased]

## [0.1.4] - 2026-12-14

### Changed

- UI 参考 lite.class 统一顶部与底部：顶栏 appBar（居中标题、详情返回、右侧登录/头像），底栏 tabBar（白底、蓝色激活态），卡片与登录样式对齐
- 顶部改为居中标题「量潮咨询」；删掉页内大标题与说明文字

## [0.1.3] - 2026-12-14

### Changed

- 删掉方案页标题下的说明文字
- 页面标题与浏览器标题改为「量潮咨询云Lite」

## [0.1.2] - 2026-12-14

### Changed

- 方案页改为卡片+详情：清单卡片只展示标题与描述，点卡片进详情看 Markdown 正文，可返回清单

## [0.1.1] - 2026-12-14

### Changed

- 底部改微信式双导航：**方案**公开看清单（不登录），**我的**才要求登录，登录后显示账号卡与退出
- Markdown 渲染改用 `react-markdown` + `remark-gfm`，删掉手写解析器
- 删掉仓内方案数据副本 `src/data/solutions.json`：清单正本在数据面，测试改用内联合成的虚构夹具
- `quanttide-consult` 升级到 `0.1.0`：标准库补齐 Domain 校验与 Application 层，`isSolution` 与 `validate` 同口径，`criteriaOf` 改从 `## 反馈` 章节提取验收标准。

## [0.1.0] - 2026-12-14

首个正式版：清单从 provider 取，本端不再带任何方案数据；登录走身份云，产物里无 `VITE_` 前缀变量。

## [0.1.0-rc.4] - 2026-12-14

### Changed

- 依赖固定到正式版：`quanttide-auth` `0.1.1`、`react-quanttide-auth` `0.1.1`（都写死版本，不给范围）。
- 去掉上一版为绕开范围冲突加的 `overrides`：`react-quanttide-auth` 0.1.1 已把依赖固定到 `quanttide-auth` 0.1.1，不再需要补丁。

## [0.1.0-rc.3] - 2026-12-14

### Changed

- `quanttide-auth` 升到 `0.1.1-alpha.1`（精确版本）：该包不再读 `VITE_QTCLOUD_AUTH_BASE_URL`，产物里彻底没有 `VITE_` 字样。
- 加 `overrides` 把 `quanttide-auth` 锁到同一版：`react-quanttide-auth` 声明的 `^0.1.0-alpha.6` 不接纳 `0.1.1-alpha.1`，否则会嵌套装一份旧的 `0.1.0`，产物里又带出那处字符串。

## [0.1.0-rc.2] - 2026-12-14

### Changed

- **构建期变量去掉 `VITE_` 前缀**（仓库约定）：改为 `QTCLOUD_CONSULT_PROVIDER_URL` 与 `QTCLOUD_AUTH_BASE_URL`，由 `vite.config.ts` 的 `injectEnv` 经 `define` 映射进 `import.meta.env`；`requireBaseUrls` 在正式构建时缺项即失败，产物不会带空地址或本地兜底。
- `main.tsx` 用注入的身份云地址显式构造 `AuthClient` 传给 `<AuthProvider client>`，不再依赖 `quanttide-auth` 包内对 `VITE_QTCLOUD_AUTH_BASE_URL` 的默认读取。

## [0.1.0-rc.1] - 2026-12-14

### Changed

- **清单从 provider 取，不再打包进构建**：`src/solutions.ts` 改成 `GET ${VITE_QTCLOUD_CONSULT_PROVIDER_URL}/solutions`，逐条过标准库 `isSolution`；`data/solutions.json` 退为种子（只给测试与 `qtcloud-consult publish` 当初次导入）。
- 清单区补三态：加载中、失败（照实显示状态码或解析原因，带「重取」）、空清单。
- 构建期注入 `VITE_QTCLOUD_CONSULT_PROVIDER_URL`（取自仓库变量 `QTCLOUD_CONSULT_PROVIDER_URL`）。
- 改一条方案不再需要重发 lite；lite 发版只跟界面与逻辑走。

## v0.1.0-beta.5

- 接入账号系统：清单要登录才出。未登录只给登录卡，不漏半屏内容；登录后顶部给账号与退出。
- 依赖 `quanttide-auth` 与 `react-quanttide-auth`，`AuthProvider` 包在根上；身份云地址由构建期 `VITE_QTCLOUD_AUTH_BASE_URL` 注入（`deploy-lite.yml` 从 `vars.QTCLOUD_AUTH_BASE_URL` 取）。

## [Unreleased]

### Changed

- 代码与数据分离：方向与方案数据移到 `src/data/solutions.json`，`solutions.ts` 只留类型与带类型的导出
- 方案数据改为 `name` / `title` / `description` / `content`，移除 `directions`、`status`、`source`、`sourceLabel`，步骤合并为 Markdown 正文
- `Solution` 类型改为从标准库 `quanttide-consult@0.1.0-alpha.1` 引入
- 方案数据改为子方案模型：`name` 取子方案唯一标识，新增 `parent` 指回父方案（升级到 `quanttide-consult@0.1.0-alpha.2`）
- 子方案命名统一为 `{parent}-{child}`，如 `devops-engineering-lifecycle-delivery`
- 方案数据补充 `id`（UUID），依赖升级到 `quanttide-consult@0.1.0-alpha.4`，测试改用标准库 `isSolution` 校验

## [0.1.0-beta.4] - 2026-12-13

### Changed

- 方案标题统一：`vibe-working` → 量潮AI办公解决方案，`vibe-coding` → 量潮AI编程解决方案

## [0.1.0-beta.3] - 2026-12-13

### Changed

- 上架清单收敛为 `vibe-working`、`vibe-coding`、`software-engineering` 三个父方案与 `software-engineering` 的两个子方案（问题收集、整理），其余方向暂不上架

## [0.1.0-beta.2] - 2026-12-10

### Added

- 上架 DevOps 工程方案（GitHub 仓库 → Git tag → GitHub Actions → 官网等上线位置）

## [0.1.0-beta.1] - 2026-11-27

### Added

- 初始化：qtcloud-consult-lite 解决方案清单（五个方向、五个在研方案，步骤与事实源入口）
