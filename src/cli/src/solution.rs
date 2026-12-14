//! 单条方案：结构与文件读取。
//!
//! `create` / `update` 吃一份单条 JSON，字段与数据面 `Solution` 同口径；
//! `get` 的输出改改就能喂回 `update`。

use serde::{Deserialize, Serialize};

use crate::Error;

/// 一条方案，字段与标准库 `Solution` 同口径。
#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
pub struct Solution {
    #[serde(default)]
    pub id: String,
    #[serde(default)]
    pub name: String,
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub parent: Option<String>,
    #[serde(default)]
    pub title: String,
    #[serde(default)]
    pub description: String,
    #[serde(default)]
    pub content: String,
}

/// 读一份方案文件。文件不合法要说清是路径问题还是格式问题。
pub fn read(path: &str) -> Result<Solution, Error> {
    let raw = std::fs::read_to_string(path).map_err(|err| Error::File {
        path: path.to_string(),
        reason: err.to_string(),
    })?;
    serde_json::from_str(&raw).map_err(|err| Error::File {
        path: path.to_string(),
        reason: err.to_string(),
    })
}

#[cfg(test)]
mod tests {
    use super::*;
    use std::fs;
    use std::io::Write;
    use std::sync::atomic::{AtomicUsize, Ordering};

    // 每个用例一份临时文件：共用一个名字会让并行的用例互相截断
    static SEQ: AtomicUsize = AtomicUsize::new(0);

    fn write_temp(content: &str) -> String {
        let n = SEQ.fetch_add(1, Ordering::Relaxed);
        let path = std::env::temp_dir().join(format!(
            "consult-solution-{}-{}.json",
            std::process::id(),
            n
        ));
        let mut f = fs::File::create(&path).unwrap();
        f.write_all(content.as_bytes()).unwrap();
        path.to_string_lossy().to_string()
    }

    #[test]
    fn reads_bare_solution_shape() {
        let path = write_temp(
            r#"{"id":"75439bbd-6949-40b3-955c-c9ded90be30c","name":"vibe-coding","title":"量潮AI编程解决方案","description":"摘要","content":"正文"}"#,
        );
        let sol = read(&path).unwrap();
        assert_eq!(sol.name, "vibe-coding");
        assert_eq!(sol.parent, None);
    }

    #[test]
    fn reads_child_solution() {
        let path = write_temp(
            r#"{"name":"a-root-child","parent":"a-root","title":"子","description":"","content":"正文"}"#,
        );
        let sol = read(&path).unwrap();
        assert_eq!(sol.parent.as_deref(), Some("a-root"));
        assert_eq!(sol.id, "");
    }

    #[test]
    fn missing_file_says_which_path() {
        let err = read("/no/such/solution.json").unwrap_err();
        assert!(err.to_string().contains("/no/such/solution.json"));
    }

    #[test]
    fn broken_json_says_reason() {
        let path = write_temp("{");
        let err = read(&path).unwrap_err();
        assert!(err.to_string().contains("读方案文件失败"));
    }
}
