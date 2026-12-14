---
name: qtcloud-consult
description: 量潮咨询云命令行 qtcloud-consult 的配套技能：对数据面方案做读写（solution list / get / create / update / delete）、处理登录令牌与单条方案文件。当要查方案清单、上架或修改删除方案、或用户提到 qtcloud-consult、方案上架、数据面清单时使用。
---

# qtcloud-consult 命令行

一句话：对着量潮咨询云数据面看方案、改方案。命令全挂在 `solution` 下，与数据面五条路由一一对应，没有别的子命令。

## 开工前

1. 确认 CLI 在：`qtcloud-consult --version`。不在就装——本仓 `cd apps/qtcloud-consult && cargo install --path src/cli`，或从 [GitHub Releases](https://github.com/quanttide/qtcloud-consult/releases) 下对应平台的二进制。
2. 默认打生产网关 `https://api.quanttide.com/qtcloud-consult`；本地开发指本地服务加 `--provider http://localhost:8080`。

## 五条命令

```bash
qtcloud-consult solution list [--parent <name>]   # 列清单，按 name 排，子方案标父
qtcloud-consult solution get <目标>               # 看一条，正文 Markdown 原样输出
qtcloud-consult solution create <文件>            # 新建，id 可省（服务端生成）
qtcloud-consult solution update <目标> <文件>      # 整条替换
qtcloud-consult solution delete <目标>            # 删除，无级联，子方案逐条删
```

写操作成功输出一行人话：`已新建/已替换/已删除 <name>（<id>）`。

## 目标认法

`<目标>` 接受 id 或 name，三条命令（get / update / delete）通用：是 UUID 形状（8-4-4-4-12）就按 id 查，否则按 name 查——`name` 是方案的唯一标识。查不到报「数据面上没有方案」，不伪装成空；同一 name 对上多条会要求改用 id。

## 方案文件

`create` / `update` 吃一份**单条方案 JSON**，字段与数据面同口径：

```json
{
  "name": "devops-engineering",
  "parent": "software-engineering",
  "title": "DevOps 工程",
  "description": "一句话摘要",
  "content": "## 需求\n\n……"
}
```

- `id` 可省；子方案必带 `parent`，且 `name` 以 `父名-` 开头，服务端按标准库校验。
- `update` 是整条替换，不是打补丁：没带的字段按空处理。**方案文件留一份底，改动在文件上做，改完 `update`，再 `get` 回读核对**——`get` 打印的是人读格式，不是 JSON，别直接当文件用。
- `update` 以命令里的目标为准：文件没带 `id` 就补上，带了且与目标不一致直接报错，不发请求。

## 认证

`list` 和 `get` 读公开，不用登录。`create` / `update` / `delete` 是写操作，要带令牌：

- 令牌从身份云共享凭据文件按地址取：`~/.config/quanttide/credentials.json`，`QTCLOUD_CREDENTIALS` 可改
- 身份云地址用 `--auth` 或 `QTCLOUD_CONSULT_AUTH_URL` 指，默认 `https://api.quanttide.com/qtcloud-auth`，**须与登录时一致**，否则那一节取不到
- 取不到令牌直接报错，不会静默降级成匿名写入——报错就去登录身份云，别绕

## 出错口径

| 报错 | 处理 |
|---|---|
| `取令牌失败` | 登录身份云，或核对 `--auth` 与登录地址一致 |
| `数据面回了 401` | 令牌过期或被撤销，重新创建令牌 |
| `数据面回了 409` | 同 id 已存在——换 `update`，或去掉文件里的 `id` 重试 |
| `数据面回了 400 invalid_solution` | 字段不过校验：`title`/`name`/`content` 为空，或子方案 `name` 没带父前缀 |
| `数据面上没有方案` | 目标不存在，先 `solution list` 核对 name |

## 事实源

命令的完整口径以本仓 `docs/api-references/cli.md` 为准，字段与路由语义看 `docs/api-references/provider.md`；与此处不一致时以文档为准并更新这份技能。
