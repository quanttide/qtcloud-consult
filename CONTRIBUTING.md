# CONTRIBUTING

qtcloud-consult 的贡献约定：数据纪律、运行命令、代码规范、发布流程。

## 数据纪律

1. **必须用 OSS**：生产持久化只走对象存储驱动（`QTCLOUD_CONSULT_STORE_DRIVER=oss`）。`file` 驱动只给本地开发与 CI——容器里只有临时盘可写，落本地文件等于实例回收即丢。驱动缺桶名或缺凭证一律拒绝启动，不静默降级到 file。
2. **禁止 `tmp/`**：store 路径、seed 数据、日志都不进临时盘——仓内不建 `tmp/` 放这些，运行时也不把持久化数据指到临时目录。测试用 Go 自带的 `t.TempDir()`（进程结束即清，不算持久化）。
3. **不从其它仓取事实源**：solutions 数据的正本只活在本仓与本仓的 OSS 桶（`<桶>`）里；不读别的仓的数据文件、不把别的仓的副本当输入。反过来，本仓数据也不外写到别处。

## 运行命令

provider（`src/provider`）：

```bash
go build ./...     # 编译
go vet ./...       # 静态检查
go test ./...      # 单测：api / config / store 三包
go run ./cmd/server # 起服务（file 驱动，默认 :8080）

docker build -t qtcloud-consult-provider .   # 容器构建（在 src/provider 下）
```

lite（`src/lite`）与 site（`src/site`）：

```bash
npm install
npm test        # vitest
npm run lint    # eslint
npm run build   # tsc -b && vite build
```

cli（`src/cli`）：

```bash
cargo test                              # 单测：清单解析与上架计划
cargo clippy --all-targets -- -D warnings
cargo fmt --check
cargo install --path src/cli            # 装到本机，命令名 qtcloud-consult
```

tests（`tests`）：

```bash
cd tests
go test ./... -count=1 -v   # 跨组件验收：lite 种子 → CLI solution CRUD → provider → CLI list
```

studio（`src/studio`）：

```bash
flutter pub get
flutter analyze
flutter test
flutter build web   # 产物在 build/web，发版时上传 OSS
```

## 代码规范

- **提交前必跑** provider 三条：`go build ./... && go vet ./... && go test ./...`，全绿才提交。
- 改到跨组件契约（清单字段、接口形状、CLI 上架计划）时，再跑 `cd tests && go test ./...`。
- 分层单向：HTTP 只在 `internal/api`，持久化只经 `internal/store`，配置只经 `internal/config`；新写法先对照 `docs/dev-guide/provider.md` 的「怎么加一个资源」。
- 响应只有一个出口（`WriteJSON`/`WriteError`），错误只有一种形状 `{"error":{"code","message"}}`。
- 密钥只经环境变量（`QTCLOUD_OSS_*`）注入：不写进代码、不进镜像层、不进文档；文档里用 `<桶>`、`<域名>`、`<密钥>` 占位。
- 文档不写真实账号、密钥、桶名、域名。

## 发布流程

provider 发版四步，顺序固定：

1. **改版本号**：`src/provider/internal/version` 的 `Version`。
2. **加 CHANGELOG**：`src/provider/CHANGELOG.md` 新增一节，标题 `[provider/v<版本>]`，按 Keep a Changelog 写 Added/Changed/Fixed。
3. **提交**：Conventional Commits 中文描述（如 `chore(provider): 版本 0.1.0-alpha.1`），CHANGELOG 与版本号在同一次提交里落地。
4. **打 tag**：`provider/v<版本>`（如 `provider/v0.1.0-alpha.1`）——tag、CHANGELOG 条目、`internal/version` 三处必须一致。推送与打 tag 需用户明示。

cli 发版三步：改 `src/cli/Cargo.toml` 的 `version`、`src/cli/CHANGELOG.md` 加一节 `v<版本>`、打 `cli/v<版本>` 标签（如 `cli/v0.1.0-alpha.1`）——三处一致。CLI 不发包仓库，装法是 `cargo install --path src/cli`。

lite 发版沿用既有流程：改 `src/lite` 版本与 CHANGELOG，打 `lite/*` tag 触发部署。

site 发版同 lite：改 `src/site/package.json` 版本与 `src/site/CHANGELOG.md`，打 `site/v<版本>` tag（如 `site/v0.1.0-alpha.1`）触发部署；package.json、CHANGELOG 条目、tag 三处一致。首次部署只建桶 / CDN / DNS，证书绑定后再单独 apply `https_force`。

studio 发版：改 `src/studio/pubspec.yaml` 的 `version`、`src/studio/CHANGELOG.md` 加一节 `## [<版本>]`，打 `studio/v<版本>` tag（如 `studio/v0.1.0-alpha.1`）——三处一致。首次部署同样只建桶 / CDN / DNS，证书绑定后再单独 apply `https_force`。

tests 发版：改 `tests/VERSION`、`tests/CHANGELOG.md` 加一节 `## [tests/v<版本>]`，打 `tests/v<版本>` tag（如 `tests/v0.1.0-alpha.1`）——三处一致。
