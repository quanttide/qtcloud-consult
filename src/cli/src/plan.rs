//! 上架计划：本地是哪一版，数据面是哪一版，差在哪。
//!
//! 这一步不碰网络也不写数据，只算；`publish` 照着计划逐条执行。

use crate::bundle::Solution;
use std::collections::HashMap;

/// 一条方案该怎么落。
#[derive(Debug, Clone, PartialEq, Eq)]
pub enum Action {
    /// 数据面没有，新建。
    Create(Solution),
    /// 数据面有但内容不同，整条替换。
    Update(Solution),
    /// 两边一样，什么都不用做。
    Unchanged(Solution),
}

impl Action {
    /// 一条一行的人话，`--dry-run` 与执行时都用它。
    pub fn describe(&self) -> String {
        match self {
            Action::Create(sol) => format!("新建  {}（{}）", sol.name, sol.title),
            Action::Update(sol) => format!("替换  {}（{}）", sol.name, sol.title),
            Action::Unchanged(sol) => format!("跳过  {}（已是最新）", sol.name),
        }
    }
}

/// 按 id 对表：本地清单里出现的方案，决定新建还是替换。
pub fn plan(local: &[Solution], remote: &HashMap<String, Solution>) -> Vec<Action> {
    local
        .iter()
        .map(|sol| match remote.get(&sol.id) {
            None => Action::Create(sol.clone()),
            Some(existing) if *existing == *sol => Action::Unchanged(sol.clone()),
            Some(_) => Action::Update(sol.clone()),
        })
        .collect()
}

/// 把数据面那份清单收成按 id 查的表。
pub fn index(remote: Vec<Solution>) -> HashMap<String, Solution> {
    remote
        .into_iter()
        .map(|sol| (sol.id.clone(), sol))
        .collect()
}

#[cfg(test)]
mod tests {
    use super::*;

    fn sol(id: &str, name: &str) -> Solution {
        Solution {
            id: id.to_string(),
            name: name.to_string(),
            parent: None,
            title: format!("{name} 的标题"),
            description: "摘要".to_string(),
            content: "正文".to_string(),
        }
    }

    #[test]
    fn creates_when_absent() {
        let actions = plan(&[sol("1", "a")], &HashMap::new());
        assert!(matches!(actions[0], Action::Create(_)));
    }

    #[test]
    fn updates_when_changed() {
        let remote = index(vec![Solution {
            title: "旧标题".to_string(),
            ..sol("1", "a")
        }]);
        let actions = plan(&[sol("1", "a")], &remote);
        assert!(matches!(actions[0], Action::Update(_)));
    }

    #[test]
    fn skips_when_same() {
        let remote = index(vec![sol("1", "a")]);
        let actions = plan(&[sol("1", "a")], &remote);
        assert!(matches!(actions[0], Action::Unchanged(_)));
    }

    #[test]
    fn same_id_different_name_is_update_not_create() {
        let remote = index(vec![sol("1", "old-name")]);
        let actions = plan(&[sol("1", "new-name")], &remote);
        assert!(matches!(actions[0], Action::Update(_)));
    }
}
