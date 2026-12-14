# 跨组件验收测试开发指南

`tests/` 是 qtcloud-consult 的跨组件验收测试（Go）：只验一条完整链路——

```text
合成方案夹具 → CLI solution create → provider 存取 → CLI solution list → 重启后仍在
```

单元测试各管一摊（provider 的 api / config / store，lite / site / studio 的前端测试，cli 的单测），这里串起真实进程与真实 HTTP。

## 结构

```
tests/
├── e2e_test.go      主链路：13 个阶段，含认证、校验、整条替换、删除与重启
├── parity_test.go   双 CLI 对拍：qtcloud-consult 与 qtconsult 输出逐字节一致
├── VERSION          测试版本号，与 tests/v* 标签、CHANGELOG 条目一致
├── CHANGELOG.md     验收测试版本条目
├── go.mod / go.sum  依赖标准库 Go 包（与 provider 同一版本）
└── README.md        验收链路、运行命令与发版口径
```

## 怎么跑

前置：Go 1.26.4+、Rust / Cargo（测试会现场构建 provider 与 CLI）。

```bash
cd tests
go test ./... -count=1 -v
```

测试只在本机起进程与假身份云（`httptest`），不访问生产数据面；provider 数据文件落在 `t.TempDir()`，进程结束即清。

- `e2e_test.go`：起 provider，经 CLI 逐条上架合成夹具，再用 HTTP 读回逐字段比对；覆盖无令牌 `401`、缺字段 `400`、同 id `409`、`parent` 过滤、`PUT` 整条替换、删除后 `404`、重启后数据仍在、落盘文件合法且按 id 排，最后核对 `/version` 与源码一致。
- `parity_test.go`：在聚合检出里构建 `qtconsult` CLI，对两个 CLI 跑同一串 `solution` 操作，归一 provider 地址后逐步骤比较输出与退出码；单仓检出找不到 `qtconsult` 时跳过。

## 发版

三处一致：

1. `tests/VERSION`；
2. `tests/CHANGELOG.md` 新增一节 `## [tests/v<版本>]`；
3. 打 tag `tests/v<版本>`（如 `tests/v0.1.0`）。

推 `tests/*` 标签时 [tests.yml](../../.github/workflows/tests.yml) 会先校验 tag ↔ `tests/VERSION` ↔ CHANGELOG，再跑一遍 `go test ./...`。
