# 安装与使用

`qtcloud-consult` 是量潮咨询云命令行工具：对着数据面看方案、改方案。装好之后，先跑通一条读命令，再按需要做增删改。

## 安装

### 下载预编译二进制

从 [GitHub Releases](https://github.com/quanttide/qtcloud-consult/releases) 下载对应平台的压缩包，解压后得到可执行文件 `qtcloud-consult`：

| 平台 | 架构 | 文件 |
|---|---|---|
| Linux | x86_64 | `qtcloud-consult-x86_64-unknown-linux-gnu.tar.gz` |
| Linux | ARM64 | `qtcloud-consult-aarch64-unknown-linux-gnu.tar.gz` |
| macOS | Intel | `qtcloud-consult-x86_64-apple-darwin.tar.gz` |
| macOS | Apple Silicon | `qtcloud-consult-aarch64-apple-darwin.tar.gz` |
| Windows | x86_64 | `qtcloud-consult-x86_64-pc-windows-msvc.tar.gz` |

Linux / macOS：

```bash
# 以 macOS Apple Silicon 为例
tar -xzf qtcloud-consult-aarch64-apple-darwin.tar.gz
sudo install -m 755 qtcloud-consult /usr/local/bin/
```

Windows：解压后把 `qtcloud-consult.exe` 放到 PATH 里的目录（例如 `%USERPROFILE%\bin`），新开终端即可使用。

macOS 首次运行若被系统拦下，到「系统设置 → 隐私与安全性」放行，或执行：

```bash
xattr -d com.apple.quarantine qtcloud-consult
```

### 从源码安装

需要本机有 Rust 工具链：

```bash
git clone https://github.com/quanttide/qtcloud-consult.git
cd qtcloud-consult
cargo install --path src/cli
```

## 验证

```bash
qtcloud-consult --version
qtcloud-consult solution list
```

`solution list` 读公开接口，不用登录；能列出数据面上的方案就算装好了。

## 看方案

命令按资源分组，当前都挂在 `solution` 下：

```bash
# 列全部方案
qtcloud-consult solution list

# 只看某个父方案下的子方案
qtcloud-consult solution list --parent software-engineering

# 看一条；目标接受 name 或 id
qtcloud-consult solution get software-engineering
```

## 改方案

`create` / `update` 吃一份单条方案 JSON 文件，字段取法与档案摘录见[方案上线指南](solution.md)：

```json
{
  "name": "devops-engineering",
  "title": "DevOps 工程",
  "description": "一句话摘要",
  "content": "## 困境\n\n…\n"
}
```

```bash
qtcloud-consult solution create devops-engineering.json                    # 新建，id 可省
qtcloud-consult solution update devops-engineering devops-engineering.json # 整条替换
qtcloud-consult solution delete devops-engineering                        # 删除
```

`update` 是整条替换，文件里没带的字段按空处理；`delete` 只删这一条，子方案不跟着删。

## 登录

`list` 与 `get` 读公开，不用登录；`create` / `update` / `delete` 是写操作，要带令牌：

- 令牌从身份云的共享凭据文件按地址取：`~/.config/quanttide/credentials.json`，`QTCLOUD_CREDENTIALS` 可改路径
- 令牌所属的身份云地址用 `--auth` 或 `QTCLOUD_CONSULT_AUTH_URL` 指定，默认 `https://api.quanttide.com/qtcloud-auth`，须与登录时一致
- 取不到令牌直接报错，不会静默降级成匿名写入

## 换数据面

默认连生产网关 `https://api.quanttide.com/qtcloud-consult`。本地开发或要连其它环境时用 `--provider` 或 `QTCLOUD_CONSULT_PROVIDER_URL` 覆盖：

```bash
qtcloud-consult solution list --provider http://localhost:8080
```

完整参数与输出口径见[命令行用法](../api-references/cli.md)。
