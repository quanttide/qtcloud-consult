# 方案上线指南

把咨询档案里的方案搬到数据面（provider），lite 在运行时从数据面取清单——**上一条方案不改 lite 代码、不发 lite 版**。流程是档案摘录 + 单条上架：

1. 档案侧确认方向有稳定入口，把方案摘录成一条记录（字段见下）
2. 写成一份单条 JSON 文件并留底——之后改动都在这份文件上做
3. `qtcloud-consult solution create devops.json` 上架；改动用 `qtcloud-consult solution update <目标> devops.json` 整条替换

上完 `qtcloud-consult solution get <目标>` 回读核对，打开 lite 页面确认渲染。方案文件是一次性载体，不必入库：方法本体的正本在档案，清单的正本在数据面。

`src/lite/src/data/solutions.json` 是 lite 的种子与测试数据，不是上架通道——上架不动它。

## 边界

- **档案是正本，数据面是清单**：方法本体留在咨询档案（quanttide-profile-of-consulting-management），数据面只存标题、描述与 Markdown 正文，正文按档案摘录；lite 只负责显示。
- **不从其它仓取事实源**：见 `CONTRIBUTING.md` 数据纪律第 3 条；构建时不拉档案仓，也不调 provider 接口。
- **lite 消费 provider**：`GET /solutions` 是 lite 的唯一数据来源，读公开、写要令牌。

## 流程

### 1. 定映射

先在档案侧确认方向有稳定入口（方向 `README.md` 或 `index.md`），再把一份方案对成一条记录：

| 字段 | 说明 |
|---|---|
| `id` | 全局唯一标识，UUID；可省，服务端生成 |
| `name` | 方案唯一标识，子方案格式 `{parent}-{child}`，如 `software-engineering-collect` |
| `parent` | 父方案，如 `devops-engineering`；顶层方案为空 |
| `title` | 方案标题 |
| `description` | 一句话摘要，取档案首段 |
| `content` | 正文 Markdown：步骤写成有序列表，说明写成段落 |

每个方案对应档案里的一个文件夹或文件：`name` 用 `{parent}-{child}`，`parent` 指回上一级。一个文件夹下可以有多条子方案。

`content` 只写定位与顺序，不复制方法本体；需要引用档案时直接写 Markdown 链接。

### 2. 写文件

一份文件一条方案，字段与数据面 `Solution` 同口径：

```json
{
  "name": "devops-engineering",
  "title": "DevOps 工程",
  "description": "从规划到监控的工程全流程规范",
  "content": "## 需求\n\n发布总出事。"
}
```

### 3. 上架与改动

```bash
qtcloud-consult solution create devops.json                    # 新建
qtcloud-consult solution update devops-engineering devops.json # 整条替换
qtcloud-consult solution delete devops-engineering             # 下架
```

- 写操作要登录：令牌从身份云的共享凭据文件按地址取，取不到直接报错、不静默降级；完整口径见[命令行用法](../api-references/cli.md)。
- `update` 是整条替换，不是打补丁：文件就是替换后的完整方案，没带的字段按空处理——所以文件要留底。
- `delete` 只删这一条，子方案不跟着删，要下架得逐条删。

### 4. 验收

```bash
qtcloud-consult solution get devops-engineering              # 字段与档案摘录一致
qtcloud-consult solution list --parent devops-engineering    # 子方案挂对了
```

再打开 `lite.consult.cloud.quanttide.com`（要登录）确认标题、描述、正文渲染出来——lite 运行时取数据面，刷新即见，不用发版。

### 种子与 lite 发版

- 上架不动 `src/lite/src/data/solutions.json`。要让新方案进 lite 的测试与方向表：种子里加一条、`src/lite/README.md` 方向表加一行、`src/lite/src/App.test.tsx` 补一条断言。
- lite 自己发版（界面与逻辑变更）走 `lite/v*` tag；检查、发版、部署见 [lite 开发指南](../dev-guide/lite.md)。

### 回退

数据面不留历史版本：改错了从档案重新摘一版 `update` 上去；删错了重新 `create`。
