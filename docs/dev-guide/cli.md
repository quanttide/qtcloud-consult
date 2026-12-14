# CLI 开发指南

`src/cli` 是量潮咨询云命令行工具：人手里的那一端，对着数据面看方案、改方案。provider 只管存取，不判断哪条该上架。

## 结构

```
src/cli/
├── src/lib.rs          库入口：只导出数据面仓储与默认基址
├── src/client.rs       HttpSolutionRepository：实现标准库 SolutionRepository 的五个动作
├── src/solution.rs     单条方案文件读取（create / update 吃的 JSON，二进制侧输入适配）
├── src/credentials.rs  按身份云地址从共享凭据文件取令牌（二进制侧 CLI 配置）
└── src/main.rs         clap 子命令、定位与错误出口、终端排版
```

领域模型 `Solution`、定位 `Target` / `resolve`、存取 Port `SolutionRepository`、错误语义 `RepositoryError` / `ApplicationError` 都来自标准库 `quanttide-consult`。本仓的库只提供 HTTP 仓储实现，qtconsult 直接依赖它，不再各写一份 HTTP。

## 怎么加一个子命令

1. 在 `client.rs` 实现对应的仓储动作；写操作走 `authorized()`，没令牌直接报错，不发注定 401 的请求；HTTP 失败按标准库契约映射成 `RepositoryError`
2. 纯逻辑（编码、文件解析、排版）提成可测的纯函数，用例覆盖分支
3. `main.rs` 里挂子命令，写前先过领域校验，输出一行人话（`已新建` / `已替换` / `已删除`）

## 发版

1. 改 `src/cli/Cargo.toml` 的 `version`
2. 在 `src/cli/CHANGELOG.md` 加一节 `## [<版本>]`——标题必须是这个形状，`release-cli.yml` 按它 grep
3. 推 `cli/v<版本>` 标签

`release-cli.yml` 的顺序固定：版本门禁（tag ↔ `Cargo.toml` ↔ CHANGELOG）→ 质量门禁（`cargo fmt --check`、`cargo test --locked`、`cargo clippy -D warnings`）→ 五平台二进制 → 挂到 GitHub Release 资产。资产名与 README 的下载表一一对应，改矩阵要同时改那张表。

## 边界

- 方案文件是一条 JSON，不读 lite 的清单、不另立第二份
- 令牌只从凭据文件取，不落配置文件、不写进仓库；取不到直接报错，不静默降级成匿名写入
