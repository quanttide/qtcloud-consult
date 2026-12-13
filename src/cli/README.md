# qtcloud-consult-cli

量潮咨询云命令行工具。分工与 qtcloud-read 一致：CLI 是人手里的那一端——读 lite 的本地清单，对着数据面做事；provider 只负责存取，不判断哪条该上架。

## 安装

### 方式一：从源码装

```bash
cargo install --path src/cli
```

### 方式二：下载预编译二进制

从 [GitHub Releases](https://github.com/quanttide/qtcloud-consult/releases) 下载对应平台的压缩包：

| 平台 | 架构 | 文件 |
|------|------|------|
| Linux | x86_64 | `qtcloud-consult-x86_64-unknown-linux-gnu.tar.gz` |
| Linux | ARM64 | `qtcloud-consult-aarch64-unknown-linux-gnu.tar.gz` |
| macOS | Intel | `qtcloud-consult-x86_64-apple-darwin.tar.gz` |
| macOS | Apple Silicon | `qtcloud-consult-aarch64-apple-darwin.tar.gz` |
| Windows | x86_64 | `qtcloud-consult-x86_64-pc-windows-msvc.tar.gz` |

## 用法

```bash
# 看数据面上已上架的方案
qtcloud-consult list

# 先算一遍：这一趟会新建几条、替换几条、跳过几条
qtcloud-consult publish src/lite/src/data/solutions.json --dry-run

# 真推：没有的新建，内容变了的整条替换，一样的不动（按 id 对表，重复跑无副作用）
qtcloud-consult publish src/lite/src/data/solutions.json
```

数据面地址用 `--provider` 或 `QTCLOUD_CONSULT_PROVIDER_URL` 改；默认走生产网关 `https://api.quanttide.com/qtcloud-consult`，本地开发指 `http://localhost:8080`。

## 登录

`list` 不用登录（读公开）；`publish` 是写操作，要带令牌：

- 令牌从身份云的共享凭据文件里按地址取：`~/.config/quanttide/credentials.json`，`QTCLOUD_CREDENTIALS` 可改
- 令牌所属的身份云地址用 `--auth` 或 `QTCLOUD_CONSULT_AUTH_URL` 改，默认 `https://api.quanttide.com/qtcloud-auth`，**须与登录时用的地址一致**，否则那一节取不到
- 取不到令牌直接报错，不会静默降级成匿名写入

## 清单从哪来

就是 lite 的 `src/lite/src/data/solutions.json`——里面那几条就是「确定上架的」。CLI 不另立清单、不藏第二份：lite 上架什么，数据面就存什么。

父方案先于子方案推：先有 `software-engineering`，才有 `software-engineering-collect` 这类子方案（子方案的 `name` 以 `父名-` 开头，服务端按标准库 `Validate` 校验）。

## 开发

```bash
cd src/cli
cargo test
cargo clippy --all-targets -- -D warnings
cargo fmt --check
```

## 发版

改 `Cargo.toml` 的 `version`、`src/cli/CHANGELOG.md` 加一节 `v<版本>`，打 `cli/v<版本>` 标签——三处一致。CLI 不发布到包仓库，装法就是 `cargo install --path src/cli`。
