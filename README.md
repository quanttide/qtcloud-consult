# qtcloud-consult

量潮咨询云应用。当前提供两件：

- **lite**（`src/lite`）——解决方案清单静态站（Vite + React）：在研发中的咨询方案按方向、方案、步骤三层上架。
- **provider**（`src/provider`）——清单的数据面服务（Go）：lite 背后的接口，让方案提交不必改前端数据文件再发版。模块 `github.com/quanttide/qtcloud-consult-provider`，二进制 `qtcloud-consult-provider`，环境变量前缀 `QTCLOUD_CONSULT_`（OSS 凭证沿用组织统一的 `QTCLOUD_OSS_`）。

## 目录

- `docs` — 产品文档：方案上线指南、开发指南、API 参考
- `src/lite` — 解决方案清单静态站（Vite + React）
- `src/provider` — 解决方案清单数据面服务（Go，见其 [README](src/provider/README.md)）

## 文档

- [方案上线指南](docs/user-guide/solution.md) — 从咨询档案同步到 lite，打 tag 发版
- [开发指南](docs/dev-guide/provider.md) — 目录落位、怎么加一个资源、服务边界
- [API 参考](docs/api-references/provider.md) — 路由、字段、状态码与错误码

## provider 命令

```bash
cd src/provider
go build ./... && go vet ./... && go test ./...   # 本地检查三条
go run ./cmd/server                                # 起服务（file 驱动）

# 发版：版本号改 internal/version，CHANGELOG 加 provider/v* 一节，
# 打 provider/v<版本> tag（如 provider/v0.1.0-alpha.1）
```

## 许可

[Apache 2.0](LICENSE)
