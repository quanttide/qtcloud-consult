# CHANGELOG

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
