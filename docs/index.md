# 量潮咨询云文档

qtcloud-consult 的产品文档：五个组件各干什么、怎么用、怎么改。

## 指南（给用的人）

- [安装与使用](user-guide/install.md) — 下载预编译二进制或从源码安装，看方案、改方案、登录与换数据面
- [方案上线指南](user-guide/solution.md) — 档案摘录成单条 JSON，`solution create` 上架到数据面

## 开发指南（给改的人）

- [总览](dev-guide/index.md) — 五个组件、字段口径与认证分界
- [provider](dev-guide/provider.md) — 目录落位、怎么加一个资源、认证与存储
- [cli](dev-guide/cli.md) — CLI 分层、上架计划怎么算、发版与二进制矩阵
- [lite](dev-guide/lite.md) — 数据来源与登录门
- [studio](dev-guide/studio.md) — Flutter 结构、构建参数与测试
- [site](dev-guide/site.md) — 定位与不接登录的理由

## 参考

- [API 参考（provider）](api-references/provider.md) — 路由、字段、状态码与错误码
- [命令行用法](api-references/cli.md) — `solution list / get / create / update / delete`
