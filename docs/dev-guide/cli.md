# CLI 开发指南

`src/cli` 是量潮咨询云命令行工具：人手里的那一端，读 lite 的清单、对着数据面做事。provider 只管存取，不判断哪条该上架。

## 结构

```
src/cli/
├── src/lib.rs          错误类型、地址解析（provider_url / auth_url）
├── src/bundle.rs       读 lite 的 solutions.json；父方案排在子方案前
├── src/client.rs       provider 四个动作：list / get / create / update
├── src/plan.rs         对表：新建 / 替换 / 跳过
├── src/credentials.rs  按身份云地址从共享凭据文件取令牌
└── src/main.rs         clap 子命令：list / publish
```

## 怎么加一个子命令

1. 在 `plan.rs` 先把「该做什么」算成纯函数（不碰网络），用例覆盖分支
2. 在 `client.rs` 加对应的 HTTP 动作；写操作走 `authorized()`，没令牌直接报错，不发注定 401 的请求
3. `main.rs` 里挂子命令，`--dry-run` 一类的「只算不写」照 `publish` 的写法

## 发版

1. 改 `src/cli/Cargo.toml` 的 `version`
2. 在 `src/cli/CHANGELOG.md` 加一节 `## [<版本>]`——标题必须是这个形状，`release-cli.yml` 按它 grep
3. 推 `cli/v<版本>` 标签

`release-cli.yml` 的顺序固定：版本门禁（tag ↔ `Cargo.toml` ↔ CHANGELOG）→ 质量门禁（`cargo fmt --check`、`cargo test --locked`、`cargo clippy -D warnings`）→ 五平台二进制 → 挂到 GitHub Release 资产。资产名与 README 的下载表一一对应，改矩阵要同时改那张表。

## 边界

- 清单不另立第二份：只读 `src/lite/src/data/solutions.json`
- 令牌只从凭据文件取，不落配置文件、不写进仓库；取不到直接报错，不静默降级成匿名写入
