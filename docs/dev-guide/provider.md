# 开发指南

给要改这份代码的开发者：目录落位、怎么加一个资源、服务边界。

## 目录落位

```
src/provider/
├── Dockerfile                 # 多阶段构建，产物 qtcloud-consult-provider
├── cmd/server/main.go         # 组装：config.Load → store.New → api.NewState → HTTP 服务
└── internal/
    ├── api/
    │   ├── router.go          # 路由表（Go 1.22+ 方法 + 路径模式）
    │   ├── cors.go            # CORS 中间件
    │   ├── cache.go           # Cache-Control: no-store 中间件
    │   ├── response.go        # WriteJSON / WriteError——成功与错误的唯一出口
    │   ├── solutions.go       # solutions CRUD 与入参规整
    │   ├── consultations.go   # consultations CRUD、四态与关联方案校验
    │   ├── state.go           # 运行态：两套资源的内存索引 + 整份落盘 + 回滚
    │   └── *_test.go
    ├── config/                # 三段式配置：默认值 → CONFIG_PATH JSON → 环境变量
    ├── store/                 # 持久化：Store 接口 + file / oss 两个驱动
    └── version/               # Version 常量，与 CHANGELOG、tag 一致
```

落位规则：

- HTTP 层只在 `internal/api`，持久化只经 `internal/store`，配置只经 `internal/config`；跨层直连（api 里读环境变量、main 里拼 JSON）都不行。
- 依赖方向单向：`cmd/server` → `api`/`config`/`store`，`api` → `store`，`store` → `config`（仅 oss 驱动读凭证）。
- 新包先写包注释，说清这一层干什么、错误怎么上抛。

## 怎么加一个资源

以加 `foo` 为例，五步：

1. **定字段**：先看标准库有没有这个模型——领域字段只活在一处，本服务用类型别名接 `quanttide-consult-toolkit` 的 Go 包（`type X = consult.X`），不在这里另立一份；服务端才作数的字段（如 id）在 `prepare` 里补。
2. **写 CRUD**：新文件 `internal/api/foos.go`，handler 复用 `prepare` 式的入参规整与 `WriteJSON`/`WriteError` 两个出口；错误码沿用 `bad_request`/`not_found`/`internal` 一族，新码先想清楚客户端拿它分支什么。
3. **挂路由**：`router.go` 里加 `mux.HandleFunc("GET /foos", …)`，路径直挂根路径，不加 `/api/v1` 前缀。
4. **落盘**：整份读、整份写仍走 `store.Store`；写操作按「先改内存 → 整份落盘 → 失败回滚」的顺序，不劈叉。
5. **测试**：`foos_test.go` 覆盖正常路径、`400`/`404`、落盘失败回滚；跑 `go build ./... && go vet ./... && go test ./...` 三条全绿再提交。

## 服务边界

- **provider 是数据面，lite 是展示面**：lite 运行时从 `GET /solutions` 取清单，不再打包方案数据；改一条方案只需写数据面，不用发 lite。两边共用标准库的 `Solution` 字段口径（`id` / `name` / `parent` / `title` / `description` / `content`）。
- **清单正本在数据面**：方案与咨询清单一律由本服务持有，各落一个对象（`solutions.json` / `consultations.json`）；lite、studio、CLI 都经接口读写，不各自另存一份，provider 也不读其它组件的文件。
- **存储驱动的分界**：`file` 只给本地与 CI，生产只走 `oss`；驱动缺配置一律拒绝启动，不静默降级。
- **错误分界**：接口只出 `code`/`message`，堆栈与底层错误细节只进日志。
- **密钥边界**：OSS 凭证只经环境变量进来，不进代码、不进镜像层、不进日志。

## 网关

生产网关是阿里云 API 网关，路由由手工维护（terraform 不管网关）。`MAPPING` 模式只透传显式映射的参数：请求头（`Authorization`、`If-Match`）与查询参数（`/solutions` 的 `parent`，`/consultations` 的 `status` / `solution` / `owner` / `urgent`）都要在 `RequestParameters`、`ServiceParameters`、`ServiceParametersMap` 三处映射齐全；改完路由要 `DeployApi` 到 `RELEASE` 才生效。已接路由记在 `manifests/terraform/outputs.tf` 的 `apigateway_apis`。

## 提交前

```bash
cd src/provider
go build ./... && go vet ./... && go test ./...
```

三条全绿（见仓根 `CONTRIBUTING.md` 的代码规范与数据纪律）再提交。

## 认证

写操作要认人，读不用。做法照 qtcloud-read：

- 依赖 `github.com/quanttide/quanttide-auth-toolkit/packages/go/pkg/identity`，客户端在 `main` 里装配一次（`identity.New(cfg.AuthBase())`）
- `AuthBase()` 由 `QTCLOUD_CONSULT_API_BASE_URL` 派生成 `<base>/qtcloud-auth`，不另立配置项
- 写 handler 第一句 `if !s.requireIdentity(w, r) { return }`：拿 `Authorization` 头回查 `/userinfo`，身份不明直接回错误体
- 错误口径固定：撤销 `token_revoked`、过期 `token_expired`、其余无效凭据 `authorization_required`，都是 401；身份云不可用 502 `auth_upstream_unavailable`，不放行
