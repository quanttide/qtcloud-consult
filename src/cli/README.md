# qtcloud-consult-cli

量潮咨询云命令行工具。分工与 qtcloud-read 一致：CLI 是人手里的那一端——读 lite 的本地清单，对着数据面做事；provider 只负责存取，不判断哪条该上架。

## 安装

### 方式一：从 crates.io 装

```bash
cargo install qtcloud-consult-cli
```

### 方式二：从源码装

```bash
cargo install --path src/cli
```

### 方式三：下载预编译二进制

从 [GitHub Releases](https://github.com/quanttide/qtcloud-consult/releases) 下载对应平台的压缩包：

| 平台 | 架构 | 文件 |
|------|------|------|
| Linux | x86_64 | `qtcloud-consult-x86_64-unknown-linux-gnu.tar.gz` |
| Linux | ARM64 | `qtcloud-consult-aarch64-unknown-linux-gnu.tar.gz` |
| macOS | Intel | `qtcloud-consult-x86_64-apple-darwin.tar.gz` |
| macOS | Apple Silicon | `qtcloud-consult-aarch64-apple-darwin.tar.gz` |
| Windows | x86_64 | `qtcloud-consult-x86_64-pc-windows-msvc.tar.gz` |

## 用法

命令都挂在 `solution` 下，与数据面的五条路由一一对应：

```bash
# 列清单（读公开）
qtcloud-consult solution list
qtcloud-consult solution list --parent software-engineering

# 看一条：目标接受 id 或 name（读公开）
qtcloud-consult solution get software-engineering

# 新建 / 整条替换 / 删除（写，要登录）
qtcloud-consult solution create devops.json
qtcloud-consult solution update software-engineering software-engineering.json
qtcloud-consult solution delete software-engineering
```

数据面地址用 `--provider` 或 `QTCLOUD_CONSULT_PROVIDER_URL` 改；默认走生产网关 `https://api.quanttide.com/qtcloud-consult`，本地开发指 `http://localhost:8080`。

## 登录

`list` 与 `get` 不用登录（读公开）；`create` / `update` / `delete` 是写操作，要带令牌：

- 令牌从身份云的共享凭据文件里按地址取：`~/.config/quanttide/credentials.json`，`QTCLOUD_CREDENTIALS` 可改
- 令牌所属的身份云地址用 `--auth` 或 `QTCLOUD_CONSULT_AUTH_URL` 改，默认 `https://api.quanttide.com/qtcloud-auth`，**须与登录时用的地址一致**，否则那一节取不到
- 取不到令牌直接报错，不会静默降级成匿名写入

## 方案文件

`create` / `update` 吃一份单条方案 JSON：`id` 可省（新建时服务端生成），子方案带 `parent` 且 `name` 以 `父名-` 开头，服务端按标准库校验。`update` 以命令里的目标为准，文件里的 `id` 与目标不一致直接报错；文件留一份底，改动在文件上做。

CLI 不读任何仓内清单文件；数据面初次导入逐条 `solution create`。

## 作为库

本包同时是库 `qtcloud_consult`：领域模型、存取契约与错误语义在标准库 `quanttide-consult`；HTTP 仓储来自标准库的 `http` feature，本库保留 `HttpSolutionRepository` 这个符号路径与数据面默认地址 `DEFAULT_PROVIDER_URL`。

```rust
use qtcloud_consult::HttpSolutionRepository;
use quanttide_consult::SolutionRepository;

let repo = HttpSolutionRepository::new("https://api.quanttide.com/qtcloud-consult", None);
let solutions = repo.list(None)?;
```

`new(base, token)` 里 `token` 只用于写操作；读公开不带。其它应用复用 HTTP 仓储时直接启用标准库的 `http` feature，不再依赖本库。

## 开发

```bash
cd src/cli
cargo test
cargo clippy --all-targets -- -D warnings
cargo fmt --check
```

## 发版

改 `Cargo.toml` 的 `version`、`src/cli/CHANGELOG.md` 加一节 `v<版本>`，打 `cli/v<版本>` 标签——三处一致。推送 tag 后 `release-cli.yml` 发五平台二进制挂 GitHub Release，并 publish 到 crates.io（凭据 `CRATES_API_TOKEN`，与标准库同一枚）；依赖方（如 qtconsult）一律按版本号消费，不走 git 依赖。
