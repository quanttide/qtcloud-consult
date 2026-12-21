# qtcloud-consult-provider

解决方案清单的数据面服务：lite 是清单站，本服务是它背后的数据面——接口提交方案，不必改前端数据文件再发版。Go 模块 `github.com/quanttide/qtcloud-consult-provider`，二进制 `qtcloud-consult-provider`。

## 资源与路由

路径直挂根路径，不带 `/api/v1` 前缀。

| 方法 | 路径 | 用途 | 成功状态码 |
|---|---|---|---|
| GET | `/healthz` | 存活检查 | 200 |
| GET | `/version` | 版本号 | 200 |
| GET | `/solutions` | 列方案（`?parent=` 精确过滤，按 `name` 排） | 200 |
| POST | `/solutions` | 新建方案 | 201 |
| GET | `/solutions/{id}` | 单条方案 | 200 |
| PUT | `/solutions/{id}` | 整条替换（`id` 以路径为准） | 200 |
| DELETE | `/solutions/{id}` | 删除 | 200 |
| GET | `/consultations` | 列咨询单（`?status=`、`?solution=` 过滤，按状态排） | 200 |
| POST | `/consultations` | 新建咨询单 | 201 |
| GET | `/consultations/{id}` | 单条咨询 | 200 |
| PUT | `/consultations/{id}` | 整条替换（`id` 以路径为准） | 200 |
| DELETE | `/consultations/{id}` | 删除 | 200 |

错误统一形状：`{"error":{"code","message"}}`。字段与状态码明细见仓根 [API 参考](../../docs/api-references/provider.md)。

写操作要带 `Authorization: Bearer`（经身份云 `/userinfo` 复核），读公开。`GET /solutions/{id}` 与写入的成功响应带 `ETag`；`PUT` 带 `If-Match` 做条件更新，对不上回 `412 precondition_failed`，不带则无条件整条替换。

字段不在这里另立一份：`Solution` 直接取自标准库 `quanttide-consult-toolkit` 的 Go 包（`github.com/quanttide/quanttide-consult-toolkit/packages/go/pkg`），lite 与其它语言包读同一份模型。

咨询单（`Consultation`）是另一套资源：问题 + 四态状态 + 关联方案名 + 实施勾选/交付/反馈，咨询页与实施页读的是同一条记录。它单独落一个对象（`consultations.json`），不与方案清单混在一个文件。

## 目录结构

```
src/provider/
├── Dockerfile                    # 多阶段构建：golang:1.26-alpine → alpine:3.20
├── go.mod / go.sum
├── cmd/server/main.go            # 组装：配置 → 存储 → 运行态 → HTTP 服务
└── internal/
    ├── api/                      # 路由、CORS、缓存控制、solutions / consultations CRUD、统一响应
    ├── config/                   # 三段式配置与校验
    ├── store/                    # 持久化：file / oss 两个驱动
    └── version/                  # 版本号（与 CHANGELOG、tag 一致）
```

## 启动命令

本地（file 驱动，默认值即可）：

```bash
cd src/provider
go run ./cmd/server
```

容器（生产走 oss 驱动，环境变量注入）：

```bash
docker build -t qtcloud-consult-provider src/provider
docker run -p 8080:8080 \
  -e QTCLOUD_CONSULT_STORE_DRIVER=oss \
  -e QTCLOUD_CONSULT_STORE_PATH=<桶> \
  -e QTCLOUD_OSS_ENDPOINT=<域名> \
  -e QTCLOUD_OSS_ACCESS_KEY_ID=<密钥ID> \
  -e QTCLOUD_OSS_ACCESS_KEY_SECRET=<密钥> \
  qtcloud-consult-provider
```

### 环境变量

配置三段式：默认值 → `CONFIG_PATH` 指向的 JSON → 环境变量逐项覆盖；任何一段不合法直接启动失败，不带病跑。

| 变量 | 默认值 | 说明 |
|---|---|---|
| `CONFIG_PATH` | — | JSON 配置文件路径 |
| `QTCLOUD_CONSULT_ADDR` | `:8080` | 监听地址 |
| `QTCLOUD_CONSULT_API_BASE_URL` | `https://api.quanttide.com` | API 网关基址；身份云由它派生成 `<base>/qtcloud-auth` |
| `QTCLOUD_CONSULT_STORE_DRIVER` | `file` | 存储驱动：`file` / `oss` |
| `QTCLOUD_CONSULT_STORE_PATH` | `data/solutions.json` | file：本地文件路径；oss：桶名 |
| `QTCLOUD_CONSULT_STORE_KEY` | `solutions.json` | oss 对象键（file 不用） |
| `QTCLOUD_CONSULT_CONSULTATIONS_PATH` | `data/consultations.json` | 咨询清单的本地文件（file 驱动） |
| `QTCLOUD_CONSULT_CONSULTATIONS_KEY` | `consultations.json` | 咨询清单的 oss 对象键（同桶、不同对象） |
| `QTCLOUD_OSS_ENDPOINT` | `oss-cn-hangzhou.aliyuncs.com` | OSS 接入点 |
| `QTCLOUD_OSS_ACCESS_KEY_ID` | — | OSS 密钥 ID（oss 驱动必填） |
| `QTCLOUD_OSS_ACCESS_KEY_SECRET` | — | OSS 密钥（oss 驱动必填） |

密钥只经环境变量注入，不写进仓库、不进镜像层。

## 验证命令

```bash
cd src/provider
go build ./...     # 编译
go vet ./...       # 静态检查
go test ./...      # 单测：api / config / store 三包

# 起服务后打接口
curl -s localhost:8080/healthz
curl -s localhost:8080/version
curl -s localhost:8080/solutions
curl -s -X POST localhost:8080/solutions \
  -H 'Content-Type: application/json' \
  -d '{"name":"devops-engineering","title":"DevOps 工程","description":"一句话摘要","content":"## 需求\n\n正文"}'
```

容器体检：

```bash
docker build -t qtcloud-consult-provider src/provider
docker run --rm -p 8080:8080 qtcloud-consult-provider
```

## 许可

随仓库 [Apache 2.0](../../LICENSE)。
