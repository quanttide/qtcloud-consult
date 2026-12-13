# 命令行用法

`qtcloud-consult` 是量潮咨询云命令行工具。它干两件事：看数据面上已上架的方案，把 lite 里定下来的方案推上去。

## 安装

从源码：

```bash
cargo install --path src/cli
```

或从 [GitHub Releases](https://github.com/quanttide/qtcloud-consult/releases) 下对应平台的压缩包解出来。

## 看清单

```bash
qtcloud-consult list
```

默认打生产网关 `https://api.quanttide.com/qtcloud-consult`；本地开发指本地服务：

```bash
qtcloud-consult list --provider http://localhost:8080
```

读公开，不需要登录。

## 上架方案

清单就是 lite 的那份 `src/lite/src/data/solutions.json`——里面那几条就是「确定上架的」。

```bash
# 先算一遍：这一趟会新建几条、替换几条、跳过几条
qtcloud-consult publish src/lite/src/data/solutions.json --dry-run

# 真推
qtcloud-consult publish src/lite/src/data/solutions.json
```

按 id 对表：没有的新建、内容变了的整条替换、一样的不动，重复跑无副作用。父方案先推，子方案后推。

写操作要登录：令牌从身份云的共享凭据文件里按地址取（`~/.config/quanttide/credentials.json`，`QTCLOUD_CREDENTIALS` 可改），地址用 `--auth` 或 `QTCLOUD_CONSULT_AUTH_URL` 指定，默认 `https://api.quanttide.com/qtcloud-auth`，须与登录时一致。取不到令牌直接报错，不会静默降级成匿名写入。
