# CHANGELOG

## v0.1.0-alpha.1

- 量潮咨询云命令行工具：`list` 看数据面上已上架的方案，`publish` 把 lite 的清单推到数据面。
- `publish` 按 id 对表：没有的新建、内容变了的整条替换、一样的不动，重复跑无副作用；`--dry-run` 只算不写。
- 父方案先于子方案推；清单直接取 `src/lite/src/data/solutions.json`，CLI 不另立第二份。
- 数据面地址走 `--provider` 或 `QTCLOUD_CONSULT_PROVIDER_URL`，默认 `http://localhost:8080`。
