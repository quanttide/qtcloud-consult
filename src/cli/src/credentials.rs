//! 令牌：身份云的命令行把它写在共享凭据文件里，这里只按身份云地址取。
//!
//! 写操作要登录；读不用。取不到令牌时不猜测、不静默降级——直接说清楚要登录。

use serde::Deserialize;
use std::collections::BTreeMap;
use std::path::PathBuf;

use crate::CredentialError;

/// 凭据文件里的一条记录（只取令牌，别的字段这里用不上）。
#[derive(Debug, Deserialize)]
struct Entry {
    token: String,
}

/// 凭据文件路径，与身份云命令行共用：`QTCLOUD_CREDENTIALS` 优先，默认 `~/.config/quanttide/credentials.json`。
pub fn path() -> PathBuf {
    match std::env::var("QTCLOUD_CREDENTIALS") {
        Ok(custom) if !custom.is_empty() => PathBuf::from(custom),
        _ => {
            let home = std::env::var("HOME").unwrap_or_else(|_| ".".to_string());
            PathBuf::from(home).join(".config/quanttide/credentials.json")
        }
    }
}

/// 从凭据文本里取身份云地址那一节。
pub fn token_from_text(text: &str, issuer: &str) -> Option<String> {
    let entries: BTreeMap<String, Entry> = serde_json::from_str(text).ok()?;
    entries.get(issuer).map(|entry| entry.token.clone())
}

/// 取令牌；文件读不到、没有这一节都要说清是哪种，别让人猜。
pub fn token(issuer: &str) -> Result<String, CredentialError> {
    let path = path();
    let text = std::fs::read_to_string(&path).map_err(|err| CredentialError {
        path: path.display().to_string(),
        reason: err.to_string(),
    })?;
    token_from_text(&text, issuer).ok_or_else(|| CredentialError {
        path: path.display().to_string(),
        reason: format!("没有 {issuer} 的令牌，先登录身份云"),
    })
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn takes_token_by_issuer() {
        let text = r#"{"https://api.example.com/qtcloud-auth":{"token":"qtpat_abc"}}"#;
        assert_eq!(
            token_from_text(text, "https://api.example.com/qtcloud-auth"),
            Some("qtpat_abc".to_string())
        );
    }

    #[test]
    fn other_issuer_is_none() {
        let text = r#"{"https://other/qtcloud-auth":{"token":"x"}}"#;
        assert_eq!(
            token_from_text(text, "https://api.example.com/qtcloud-auth"),
            None
        );
    }

    #[test]
    fn broken_json_is_none() {
        assert_eq!(token_from_text("{", "issuer"), None);
    }

    #[test]
    fn missing_file_says_which_path() {
        std::env::set_var("QTCLOUD_CREDENTIALS", "/no/such/credentials.json");
        let err = token("issuer").unwrap_err();
        assert!(err.to_string().contains("/no/such/credentials.json"));
        std::env::remove_var("QTCLOUD_CREDENTIALS");
    }
}
