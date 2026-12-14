# 模块划分

| 模块 | 文件 | 职责 |
|---|---|---|
| 入口 | `lib/main.dart` | 读 `QTCLOUD_CONSULT_PROVIDER_URL`，起 `StudioApp` |
| 外壳 | `lib/app.dart` | 主题、已配置 / 未配置分流 |
| 契约 | `package:quanttide_consult/quanttide_consult.dart` | 标准库的 `Solution`：id / name / parent / title / description / content |
| 数据面 | `lib/services/provider_service.dart` | 实现只读 `SolutionQueryRepository` Port，把 HTTP 与 `{"error":{"code","message"}}` 收成 `RepositoryError` 子类 |
| 台账 | `lib/screens/solution_list_screen.dart` | 加载、错误重试、空态、点击进详情 |
| 详情 | `lib/screens/solution_detail_screen.dart` | 标识、摘要、可选中正文 |

## 边界

- 读公开、写要身份云 Bearer；首版只接读，不在客户端存令牌。
- 方案正文是 Markdown 原文，详情页按纯文本展示，不另立渲染方言。
- 方案数据的事实源在 provider 桶，Studio 不留第二份副本。
