# tests

qtcloud-consult 的跨组件验收测试。单元测试各管一摊，这里只验一条完整的路：

```text
lite 种子 → CLI solution create → provider 存取 → CLI solution list → 重启后仍在
```

一条方案从 `src/lite/src/data/solutions.json` 出发，经 CLI 逐条建到 provider；随后用接口读、过滤，用 CLI 改写、删除，再把 provider 重启一次，确认数据没丢；最后用 CLI `solution list` 读回同一份清单。

## 覆盖什么

- **认证分界**：读公开；无令牌写回 `401 authorization_required`。
- **契约一致**：种子逐条过标准库 `Solution.Validate`，建上去再读回来逐字段相同。
- **CLI 读写**：`solution create` 逐条上架、`get` 按 name / id 认目标且不存在报错、`update` 整条替换（文件 id 与目标不一致直接报错）、`delete` 删子方案、`list` 带 `--parent` 过滤。
- **接口行为**：`parent` 精确过滤、单条读取、缺字段 `400`、同 id `409`、整条替换、删除后 `404`。
- **持久化**：重启 provider 后数据仍在，落盘文件合法且按 id 排。
- **版本**：`/version` 与 `src/provider/internal/version` 一致；`tests/VERSION` 与 CHANGELOG 条目一致。

## 运行

前置：Go 1.26+、Rust/Cargo（测试会构建 provider 与 CLI）。

```bash
cd tests
go test ./... -v
```

测试只在本机起进程与假身份云，不访问生产数据面；数据文件落在 `t.TempDir()`，进程结束即清。

## 发版

三处一致：

1. `tests/VERSION`；
2. `tests/CHANGELOG.md` 新增一节 `## [tests/v<版本>]`；
3. 打 tag `tests/v<版本>`（如 `tests/v0.1.0-alpha.1`）。
