# 命令行用法

`qtcloud-consult` 是量潮咨询云命令行工具：看数据面上的方案，对它们做增删改；也能查看团队成员的咨询问题并回答。命令按资源分组，`solution` 与数据面的五条方案路由一一对应；咨询挂在 `consultation` 下：

```text
qtcloud-consult solution list      列清单
qtcloud-consult solution get       看一条
qtcloud-consult solution create    新建
qtcloud-consult solution update    整条替换
qtcloud-consult solution delete    删除

qtcloud-consult consultation list    列咨询单
qtcloud-consult consultation get     看一条
qtcloud-consult consultation reply   直接答复
qtcloud-consult consultation adopt   采用方案并开始实施
qtcloud-consult consultation steps   改写本单实施清单
qtcloud-consult consultation check   勾选 / 取消实施步骤
qtcloud-consult consultation deliver 提交交付物
qtcloud-consult consultation feedback 提交效果反馈
qtcloud-consult consultation create  新建咨询单
qtcloud-consult consultation delete  删除咨询单
```

下面写 `<目标>` 的地方，都接受 id 或 name：是 UUID 就按 id 查，否则按 name 查（`name` 是方案的唯一标识）。

## 安装

从源码：

```bash
cargo install --path src/cli
```

或从 [GitHub Releases](https://github.com/quanttide/qtcloud-consult/releases) 下对应平台的压缩包解出来。

## 全局参数

| 参数 | 环境变量 | 默认 |
|---|---|---|
| `--provider` | `QTCLOUD_CONSULT_PROVIDER_URL` | `https://api.quanttide.com/qtcloud-consult` |
| `--auth` | `QTCLOUD_CONSULT_AUTH_URL` | `https://api.quanttide.com/qtcloud-auth` |

`--provider` 指数据面，本地开发用 `--provider http://localhost:8080` 指本地服务；`--auth` 指令牌所属的身份云地址，须与登录时一致。两个参数对所有子命令生效。

## 看清单

```bash
qtcloud-consult solution list

# 只看某个父方案下的子方案
qtcloud-consult solution list --parent software-engineering
```

按 `name` 排，子方案标出父方案。读公开，不需要登录。

## 看一条

```bash
qtcloud-consult solution get software-engineering
qtcloud-consult solution get 857b440a-…
```

整条打出来，正文是 Markdown 原样输出。查不到直接报错，不伪装成空。读公开，不需要登录。

## 新建

文件是一条方案的 JSON，字段与数据面 `Solution` 同口径；`id` 可省，服务端生成。

```bash
qtcloud-consult solution create devops.json
```

```json
{
  "name": "devops-engineering",
  "title": "DevOps 工程",
  "description": "一句话摘要",
  "content": "## 困境\n\n发布总出事。"
}
```

子方案在文件里带 `parent`，且 `name` 以 `父名-` 开头——服务端按标准库校验，不通过回 400。

## 整条替换

```bash
qtcloud-consult solution update software-engineering software-engineering.json
```

是整条替换，不是打补丁：文件就是替换后的完整方案，没带的字段按空处理。文件里的 `id` 与命令目标不一致直接报错；文件里缺 `id` 时补目标 `id`。

## 删除

```bash
qtcloud-consult solution delete software-engineering
```

删了就没了，没有回收站。只删这一条，子方案不跟着删，要删得逐条删。

## 认证

`list` 和 `get` 读公开，不用登录。方案与咨询的写操作（`create` / `update` / `delete`，以及咨询的 `reply` / `adopt` / `steps` / `check` / `deliver` / `feedback`）都要带令牌：从身份云的共享凭据文件里按地址取（`~/.config/quanttide/credentials.json`，`QTCLOUD_CREDENTIALS` 可改），地址就是上面的 `--auth`，须与登录时一致。取不到令牌直接报错，不会静默降级成匿名写入。

## 查看团队成员的咨询

读公开，不用登录：

```bash
# 全部咨询单，待响应在前
qtcloud-consult consultation list

# 按提问人 / 状态 / 关联方案 / 是否阻塞过滤
qtcloud-consult consultation list --owner 小王
qtcloud-consult consultation list --status pending --urgent true

# 看一条：问题、期望、背景、状态、关联方案、实施步骤与勾选、交付物与反馈
qtcloud-consult consultation get <id>
```

提问人来自咨询单的 `owner`（登录身份名）；`--owner` 精确匹配。`--urgent` 收 `true` / `false`。

## 回答咨询

四态流转与 studio 同口径；写操作要登录令牌，反馈的作者与提问归属由服务端按调用方身份回填，不用自己填：

```bash
# 直接答复：不关联方案，写答复进交付并进入待验证
qtcloud-consult consultation reply <id> --text "用 CI 模板"

# 采用方案并开始实施：按方案 ## 处方 的编号步骤初始化本单实施清单与勾选
# （处方没有编号步骤时退回 ## 反馈 的验收标准）
qtcloud-consult consultation adopt <id> --solution devops-engineering

# 改写本单实施清单：文件一行一步；勾选按位置保留，新增补未勾、缩短截断
qtcloud-consult consultation steps <id> steps.txt

# 勾选第 1 步（从 1 开始计数），--undo 取消勾选
qtcloud-consult consultation check <id> --step 1
qtcloud-consult consultation check <id> --step 1 --undo

# 提交交付物（有勾选时必须全部勾完）
qtcloud-consult consultation deliver <id> --text "交付物链接"

# 提交效果反馈：resolved 进入已解决，partial / unresolved 退回待响应
qtcloud-consult consultation feedback <id> --result resolved --note "好了" --proof "验证链接"
```

新建吃一份单条咨询 JSON（`id` 可省，`question` / `hope` 必填；`owner` 留空按调用方身份补）；`consultation get` 逐条显示本单实施步骤原文（旧数据没有步骤时退回显示第几步）；`delete` 删掉一条，没有回收站。
