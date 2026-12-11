# 用户指南

qtcloud-consult-provider 怎么起、怎么配。

## 怎么起

三步：起进程 → 读配置 → 校验不通过就退出。

**本地开发**（file 驱动，零配置）：

```bash
cd src/provider
go run ./cmd/server
```

监听 `:8080`，数据落在 `data/solutions.json`（首次写入自动建目录）。

**生产容器**（oss 驱动）：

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

镜像非 root 运行，`EXPOSE 8080`。收到 SIGTERM 后优雅关闭（上限 10 秒）。

## 怎么配

配置三段式，顺序固定：**默认值 → `CONFIG_PATH` JSON → 环境变量逐项覆盖**。任何一段不合法，进程直接退出，不带病跑。

### 环境变量表

| 变量 | 默认值 | 说明 |
|---|---|---|
| `CONFIG_PATH` | — | JSON 配置文件路径；给了就先读它 |
| `QTCLOUD_CONSULT_ADDR` | `:8080` | 监听地址 |
| `QTCLOUD_CONSULT_STORE_DRIVER` | `file` | 存储驱动，只认 `file` / `oss` |
| `QTCLOUD_CONSULT_STORE_PATH` | `data/solutions.json` | 含义随驱动变：file 是本地文件路径，oss 是桶名 |
| `QTCLOUD_CONSULT_STORE_KEY` | `solutions.json` | oss 对象键，file 驱动不用 |
| `QTCLOUD_OSS_ENDPOINT` | `oss-cn-hangzhou.aliyuncs.com` | OSS 接入点，结尾 `/` 会被剥掉 |
| `QTCLOUD_OSS_ACCESS_KEY_ID` | — | OSS 密钥 ID，oss 驱动必填 |
| `QTCLOUD_OSS_ACCESS_KEY_SECRET` | — | OSS 密钥，oss 驱动必填 |

覆盖只认非空值：环境变量为空字符串不会抹掉默认值。

### JSON 配置文件

`CONFIG_PATH` 指向的文件字段与上表一一对应（蛇形命名），例：

```json
{
  "addr": ":9090",
  "store_driver": "file",
  "store_path": "data/solutions.json"
}
```

### 驱动选择

- **file**：本地开发与测试。生产不用——容器里只有临时盘可写，实例回收即丢。
- **oss**：生产。桶名或凭证缺任一项，启动即失败，不给空默认、不静默降级到 file。

密钥只经环境变量注入，不写进仓库、不进镜像层、不出现在日志里。

## 验证起没起对

```bash
curl -s localhost:8080/healthz   # {"status":"ok"}
curl -s localhost:8080/version   # {"version":"0.1.0-alpha.1"}
curl -s localhost:8080/solutions # []（空存储起步）
```

启动失败时看日志首行：配置不合法、存储初始化失败、数据加载失败三种都会带着原因退出。
