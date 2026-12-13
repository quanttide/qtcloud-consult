# 方案上线指南

把咨询档案里的方案搬到 lite 清单站。这条流程是**手工同步 + 打 tag 发版**：lite 不在构建时读档案仓，也不经过 provider——方案数据抄进 `src/lite/src/data/solutions.json`，随 `lite/*` tag 构建进静态包，上传 OSS 后刷新 CDN。

## 边界

- **档案是正本，lite 是清单**：方法本体留在咨询档案（quanttide-profile-of-consulting-management），lite 只存方向、定位、步骤与事实源入口，`source` 链回档案。
- **不从其它仓取事实源**：见 `CONTRIBUTING.md` 数据纪律第 3 条；构建时不拉档案仓，也不调 provider 接口。
- **provider 是另一条数据面**：它提供 `/solutions` 接口，但 lite 不消费；本仓的 workflow 也只部署 lite。上线清单内容不需要动 provider。

## 流程

### 1. 定映射

先在档案侧确认方向有稳定入口（方向 `README.md` 或 `index.md`），再定这几件事：

| 事项 | 说明 |
|---|---|
| 方向键 | 英文 key，如 `software-engineering` |
| 方向标签 | 页面上的中文标题，如「软件工程」 |
| 方向 note | 一句话，取档案方向页首句 |
| 上榜方案 | 一个方向可以上一条或多条 |
| 状态 | `wip`：步骤已分解；`draft`：方案已形成、步骤待补 |
| 事实源 | 指向档案里的方案页或方向页 |

### 2. 改数据

数据在 `src/lite/src/data/solutions.json`，类型在 `src/lite/src/solutions.ts`：

1. `solutions.ts` 的 `Direction` 联合类型加方向键；
2. `data/solutions.json` 的 `directions` 加 `{ key, label, note }`，数组顺序即页面顺序；
3. 同文件的 `solutions` 加条目：`name`、`direction`、`status`、`summary`、`steps`、`source`、`sourceLabel`。

`steps` 只写定位与顺序，不复制方法本体；`summary` 取档案首段一句话；`source` 用档案仓的 `blob/main/...` 地址。

### 3. 改测试

`src/lite/src/App.test.tsx` 里三处会随数据变：

- 方向顺序断言；
- 方案数与状态计数；
- 事实源链接数。

建议再给新方向补一条断言：H2 出现、卡片含关键结论、链接指向档案仓。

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

打开页面确认新方向、卡片、事实源链接都在；静态资源 hash 应已更新。

### 回退

workflow 只认 tag，最稳的回退是再发一个版本、把数据指回旧内容；不要直接删 OSS 里的旧资源，留着可回退。
