# CHANGELOG

## [0.1.3] - 2026-12-21

- 咨询单本地模型补 `steps` 本单实施步骤：`consultation get` 逐条显示步骤原文（旧数据没有步骤时退回显示第几步）；`adopt` 按方案 `## 处方` 的编号步骤初始化实施清单与勾选，没有编号步骤时退回 `## 反馈` 验收标准。
- 新增 `consultation steps <id> <file>`：从一行一步的文本文件改写本单实施清单，已有勾选按位置保留，新增补未勾、缩短截断。
- 咨询命令改用本地 HTTP 仓储（直接依赖 `ureq`），保留 ETag / If-Match，读写不丢 `steps` 字段。

## [0.1.2] - 2026-12-21

- 依赖标准库 `quanttide-consult` 0.1.3：新增 `consultation` 子命令，查看团队成员的咨询问题并回答。
- `consultation list` 支持 `--status` / `--solution` / `--owner` / `--urgent` 过滤（读公开）；`consultation get <id>` 看单条。
- 回答动作：`reply`（直接答复）、`adopt --solution`（采用方案开始实施）、`check --step`（勾选/`--undo` 取消）、`deliver`（提交交付物）、`feedback --result`（提交效果反馈）、`create`、`delete`；写操作要登录令牌。
- lib 再导出 `HttpConsultationRepository`（`qtcloud_consult::HttpConsultationRepository`），供其它应用复用。
- `consultation` 的 `adopt` / `check` 按方案名从方案清单取验收标准条数，状态流转与 studio 咨询试点同口径。

## [0.1.1] - 2026-12-15

- HTTP 仓储改用标准库 `quanttide-consult` 0.1.2 的 `http` feature，删本地 `client` 实现（`src/client.rs` 只保留 `pub use`）；lib 公开路径（`qtcloud_consult::HttpSolutionRepository` / `client::HttpSolutionRepository`）与 `DEFAULT_PROVIDER_URL` 不变，行为不变。
- 依赖补标准库的 `http` feature，移除直接依赖 `ureq`。

## [0.1.0]

正式版（同 0.1.0-rc.2，无功能变更）。

## [0.1.0-rc.2]

- 发版工作流把 macOS 双架构合并到一个构建 job，避免 macOS runner 排队卡住发布。

## [0.1.0-rc.1]

- 依赖标准库 `quanttide-consult` 0.1.1 的 `serde` 与 `cli` feature：删私有报文 DTO 与 `solution.rs`，`SolutionCommand` / `execute` / 渲染 / 校验 / 退出码统一由标准库提供；`main.rs` 只保留全局参数、凭据与仓库装配。
- 改用标准库 `quanttide-consult` 的 `Solution`、`SolutionRepository`、`Target`、`resolve`、错误类型；删本地模型副本与错误枚举，定位与退出码行为与标准库统一。
- HTTP 仓储实现提为公开库 API：`qtcloud_consult::HttpSolutionRepository::new(base, token)`；lib 名从 `qtcloud_consult_cli` 改成 `qtcloud_consult`，供 qtconsult 复用。
- 文件入参类型改为 `PathBuf`；`update` 的 id 不一致回 `Validation`，文案随标准库。

## [0.1.0-beta.1]

- 命令重组为 `solution list / get / create / update / delete`，与数据面五条路由一一对应；删掉顶层 `list` 与 `publish`。
- `list` 加 `--parent` 过滤；`get` / `update` / `delete` 的目标接受 id 或 name（UUID 形状按 id 查，否则按 name 查）。
- `create` / `update` 吃单条方案 JSON 文件；`update` 以命令里的目标为准，文件里的 `id` 与目标不一致直接报错。
- 不再读 lite 的 `solutions.json`：`publish` 的批量对表与 `--dry-run` 一并移除，数据面初次导入逐条 `solution create`。

## [0.1.0-alpha.4]

- 发版走 `.github/workflows/release-cli.yml`：`cli/v*` 标签先过版本门禁（tag ↔ `Cargo.toml` ↔ CHANGELOG）与质量门禁（fmt / test / clippy），再出五平台二进制挂到 GitHub Release 资产上。
- README 补下载表与资产名，和 workflow 里的矩阵一一对应。

## [0.1.0-alpha.3]

- 默认数据面改成生产网关 `https://api.quanttide.com/qtcloud-consult`（与 qtcloud-read 一致）；本地开发用 `--provider http://localhost:8080` 覆盖。
- 网关侧七条路由已建并发布：`GET /healthz`、`GET /version`、`GET|POST /solutions`、`GET|PUT|DELETE /solutions/{id}`。

## [0.1.0-alpha.2]

- `publish` 要登录：写操作带 `Authorization: Bearer <令牌>`，令牌从身份云的共享凭据文件按地址取（`~/.config/quanttide/credentials.json`，`QTCLOUD_CREDENTIALS` 可改）；取不到令牌直接报错，不发注定 401 的请求。
- 令牌所属身份云地址用 `--auth` 或 `QTCLOUD_CONSULT_AUTH_URL` 指定，默认 `https://api.quanttide.com/qtcloud-auth`，须与登录时一致。
- `list` 仍不需要登录：读公开。

## [0.1.0-alpha.1]

- 量潮咨询云命令行工具：`list` 看数据面上已上架的方案，`publish` 把 lite 的清单推到数据面。
- `publish` 按 id 对表：没有的新建、内容变了的整条替换、一样的不动，重复跑无副作用；`--dry-run` 只算不写。
- 父方案先于子方案推；清单直接取 `src/lite/src/data/solutions.json`，CLI 不另立第二份。
- 数据面地址走 `--provider` 或 `QTCLOUD_CONSULT_PROVIDER_URL`，默认 `http://localhost:8080`。
