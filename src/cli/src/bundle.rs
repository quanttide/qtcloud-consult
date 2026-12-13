//! 本地清单：lite 的 `data/solutions.json`，一条方案一份。
//!
//! lite 的数据就是「定下来要上架的」那一份：CLI 不另立清单，也不藏第二份。

use serde::{Deserialize, Serialize};
use std::fs;

use crate::Error;

/// 一条方案，字段与标准库 `Solution` 同口径。
#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
pub struct Solution {
    pub id: String,
    pub name: String,
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub parent: Option<String>,
    pub title: String,
    #[serde(default)]
    pub description: String,
    #[serde(default)]
    pub content: String,
}

/// 清单文件：lite 用 `{ "solutions": [...] }` 包一层。
#[derive(Debug, Clone, Deserialize)]
pub struct Bundle {
    pub solutions: Vec<Solution>,
}

/// 读清单文件。文件不合法要说清是路径问题还是格式问题。
pub fn read(path: &str) -> Result<Bundle, Error> {
    let raw = fs::read_to_string(path).map_err(|err| Error::Bundle {
        path: path.to_string(),
        reason: err.to_string(),
    })?;
    serde_json::from_str(&raw).map_err(|err| Error::Bundle {
        path: path.to_string(),
        reason: err.to_string(),
    })
}

impl Bundle {
    /// 父方案排在子方案前面：先有方案，才有它的子方案。
    pub fn ordered(&self) -> Vec<&Solution> {
        let mut roots: Vec<&Solution> = self
            .solutions
            .iter()
            .filter(|s| s.parent.is_none())
            .collect();
        let mut children: Vec<&Solution> = self
            .solutions
            .iter()
            .filter(|s| s.parent.is_some())
            .collect();
        roots.sort_by(|a, b| a.name.cmp(&b.name));
        children.sort_by(|a, b| a.name.cmp(&b.name));
        roots.extend(children);
        roots
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use std::io::Write;
    use std::sync::atomic::{AtomicUsize, Ordering};

    // 每个用例一份临时文件：共用一个名字会让并行的用例互相截断
    static SEQ: AtomicUsize = AtomicUsize::new(0);

    fn write_temp(content: &str) -> String {
        let n = SEQ.fetch_add(1, Ordering::Relaxed);
        let path =
            std::env::temp_dir().join(format!("consult-bundle-{}-{}.json", std::process::id(), n));
        let mut f = fs::File::create(&path).unwrap();
        f.write_all(content.as_bytes()).unwrap();
        path.to_string_lossy().to_string()
    }

    #[test]
    fn reads_lite_shape() {
        let path = write_temp(
            r#"{"solutions":[{"id":"75439bbd-6949-40b3-955c-c9ded90be30c","name":"vibe-coding","title":"量潮AI编程解决方案","description":"摘要","content":"正文"}]}"#,
        );
        let bundle = read(&path).unwrap();
        assert_eq!(bundle.solutions.len(), 1);
        assert_eq!(bundle.solutions[0].name, "vibe-coding");
        assert!(bundle.solutions[0].parent.is_none());
    }

    #[test]
    fn missing_file_says_which_path() {
        let err = read("/no/such/solutions.json").unwrap_err();
        assert!(err.to_string().contains("/no/such/solutions.json"));
    }

    #[test]
    fn broken_json_says_reason() {
        let path = write_temp("{");
        let err = read(&path).unwrap_err();
        assert!(err.to_string().contains("读清单失败"));
    }

    #[test]
    fn parents_come_before_children() {
        let path = write_temp(
            r#"{"solutions":[
                {"id":"2","name":"a-root-child","parent":"a-root","title":"子","description":"","content":""},
                {"id":"1","name":"a-root","title":"父","description":"","content":""}
            ]}"#,
        );
        let bundle = read(&path).unwrap();
        let order: Vec<&str> = bundle.ordered().iter().map(|s| s.name.as_str()).collect();
        assert_eq!(order, vec!["a-root", "a-root-child"]);
    }
}
