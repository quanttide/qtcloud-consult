# 方案上线指南

把咨询档案里的方案搬到数据面（provider），lite 在运行时从数据面取清单。这条流程是**档案摘录 + 单条上架**：改一条方案不再需要重发 lite。

1. 在档案侧确认方向有稳定入口，把方案摘录成一条记录（字段见下）
2. 写成一份单条 JSON 文件（`qtcloud-consult solution get` 的输出改改就是）
3. `qtcloud-consult solution create devops.json` 新建；之后改动用 `qtcloud-consult solution update <目标> devops.json`

`src/lite/src/data/solutions.json` 是 lite 的种子与测试数据；运行时的清单在数据面上。

## 边界

- **档案是正本，数据面是清单**：方法本体留在咨询档案（quanttide-profile-of-consulting-management），数据面只存标题、描述与 Markdown 正文，正文按档案摘录；lite 只负责显示。
- **不从其它仓取事实源**：见 `CONTRIBUTING.md` 数据纪律第 3 条；构建时不拉档案仓，也不调 provider 接口。
- **lite 消费 provider**：`GET /solutions` 是 lite 的唯一数据来源，读公开、写要令牌。

## 流程

### 1. 定映射

先在档案侧确认方向有稳定入口（方向 `README.md` 或 `index.md`），再把一份方案对成 lite 的一条记录：

| 字段 | 说明 |
|---|---|
| `id` | 全局唯一标识，UUID |
| `name` | 子方案唯一标识，格式 `{parent}-{child}`，如 `software-engineering-collect` |
| `parent` | 父方案，如 `devops-engineering`；顶层方案为空 |
| `title` | 方案标题 |
| `description` | 一句话摘要，取档案首段 |
| `content` | 正文 Markdown：步骤写成有序列表，说明写成段落 |

### 2. 改数据

数据在 `src/lite/src/data/solutions.json`，`solutions` 数组加一条记录即可；`Solution` 类型来自标准库 `quanttide-consult`，字段不变时不用改 lite 代码。要加字段，先改标准库并发版，再升级 lite 依赖。

每个方案对应档案里的一个文件夹或文件：`name` 用 `{parent}-{child}`，`parent` 指回上一级。一个文件夹下可以有多条子方案。

`content` 只写定位与顺序，不复制方法本体；需要引用档案时直接写 Markdown 链接。

### 3. 改测试

`src/lite/src/App.test.tsx` 会随数据变：

- 标题顺序断言；
- 描述与正文渲染断言；
- 字段集合断言。

给新方案补一条断言即可，不必把数据再抄一遍。

### 4. 同步文档

- `src/lite/README.md` 的方向表加一行；
- `src/lite/CHANGELOG.md` 记一条。

### 5. 本地验证

```bash
cd src/lite
npm test && npm run lint && npm run build
```

三条全绿再发版。

### 6. 发版（三处一致）

1. `src/lite/package.json` 的 `version` 加一档（如 `0.1.0-beta.3`）；
2. `src/lite/CHANGELOG.md` 新增一节 `## [0.1.0-beta.3] - YYYY-MM-DD`，写 Added；
3. 提交，例如 `feat(lite): 上架软件工程方案`，版本号与 CHANGELOG 同一次提交；
4. 打 tag `lite/v0.1.0-beta.3`。tag、CHANGELOG 条目、`package.json` 三处一致。

### 7. 上线

```bash
git push origin main
git push origin lite/v0.1.0-beta.3
```

`.github/workflows/deploy-lite.yml` 只由 `lite/**` tag 触发：构建 `src/lite`，上传 OSS 桶 `qtcloud-consult-lite`，刷新 CDN `lite.consult.cloud.quanttide.com`。

推送 tag 即部署，执行前需用户明示。

### 8. 验收

```bash
curl -I https://lite.consult.cloud.quanttide.com/   # index.html 应为 no-cache
```

打开页面确认标题、描述、正文都在；静态资源 hash 应已更新。

### 回退

workflow 只认 tag，最稳的回退是再发一个版本、把数据指回旧内容；不要直接删 OSS 里的旧资源，留着可回退。
