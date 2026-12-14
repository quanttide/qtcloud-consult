//! 单条方案文件：读取 JSON 并转成标准库的 [`Solution`]。
//!
//! `create` / `update` 吃一份单条 JSON，字段与数据面 `Solution` 同口径；
//! `get` 的输出改改就能喂回 `update`。

use std::path::Path;

use quanttide_consult::Solution;
use serde::Deserialize;

use crate::CliError;

/// 文件里的报文形状：标准库 `serde` feature 落地后整段删。
#[derive(Debug, Deserialize)]
struct SolutionFile {
    #[serde(default)]
    id: String,
    #[serde(default)]
    name: String,
    #[serde(default)]
    parent: Option<String>,
    #[serde(default)]
    title: String,
    #[serde(default)]
    description: String,
    #[serde(default)]
    content: String,
}

impl From<SolutionFile> for Solution {
    fn from(file: SolutionFile) -> Self {
        let solution = Solution::new(
            file.id,
            file.name,
            file.title,
            file.description,
            file.content,
        );
        match file.parent.filter(|parent| !parent.is_empty()) {
            Some(parent) => solution.with_parent(parent),
            None => solution,
        }
    }
}

/// 读一份方案文件。文件不合法要说清是路径问题还是格式问题。
pub fn read(path: &Path) -> Result<Solution, CliError> {
    let display = path.display().to_string();
    let raw = std::fs::read_to_string(path).map_err(|err| CliError::File {
        path: display.clone(),
        reason: err.to_string(),
    })?;
    let file: SolutionFile = serde_json::from_str(&raw).map_err(|err| CliError::File {
        path: display,
        reason: err.to_string(),
    })?;
    Ok(Solution::from(file))
}

#[cfg(test)]
mod tests {
    use super::*;
    use std::fs;
    use std::io::Write;
    use std::sync::atomic::{AtomicUsize, Ordering};

    // 每个用例一份临时文件：共用一个名字会让并行的用例互相截断
    static SEQ: AtomicUsize = AtomicUsize::new(0);

    fn write_temp(content: &str) -> std::path::PathBuf {
        let n = SEQ.fetch_add(1, Ordering::Relaxed);
        let path = std::env::temp_dir().join(format!(
            "consult-solution-{}-{}.json",
            std::process::id(),
            n
        ));
        let mut f = fs::File::create(&path).unwrap();
        f.write_all(content.as_bytes()).unwrap();
        path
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
        let err = read(Path::new("/no/such/solution.json")).unwrap_err();
        assert!(err.to_string().contains("/no/such/solution.json"));
    }

    #[test]
    fn broken_json_says_reason() {
        let path = write_temp("{");
        let err = read(&path).unwrap_err();
        assert!(err.to_string().contains("读方案文件失败"));
    }
}
