//! 量潮咨询云命令行工具。
//!
//! 分工与 qtcloud-read 一致：CLI 是人手里的那一端——对着数据面看方案、改方案；
//! provider 只负责存取，不判断哪条该上架。

pub mod client;
pub mod credentials;
pub mod solution;

use thiserror::Error;

/// 数据面地址：默认走生产网关，本地开发用 `--provider http://localhost:8080` 改。
pub const DEFAULT_PROVIDER_URL: &str = "https://api.quanttide.com/qtcloud-consult";

#[derive(Debug, Error)]
pub enum Error {
    #[error("读方案文件失败：{path}：{reason}")]
    File { path: String, reason: String },

    #[error("连不上数据面 {url}：{reason}")]
    Provider { url: String, reason: String },

    #[error("数据面回了 {status}：{body}")]
    Response { status: u16, body: String },

    #[error("数据面给的清单读不出来：{0}")]
    Decode(String),

    #[error("数据面上没有方案：{0}")]
    NotFound(String),

    #[error("name「{0}」对上 {1} 条方案，改用 id")]
    Ambiguous(String, usize),

    #[error("取令牌失败：{path}：{reason}")]
    Credentials { path: String, reason: String },
}

/// 身份云地址：`QTCLOUD_CONSULT_AUTH_URL` 优先，须与登录时用的地址一致。
pub fn auth_url() -> String {
    match std::env::var("QTCLOUD_CONSULT_AUTH_URL") {
        Ok(value) if !value.is_empty() => value.trim_end_matches('/').to_string(),
        _ => "https://api.quanttide.com/qtcloud-auth".to_string(),
    }
}

/// 数据面地址：环境变量没设就落到默认值。
pub fn provider_url(explicit: Option<&str>) -> String {
    explicit
        .map(str::trim)
        .filter(|s| !s.is_empty())
        .unwrap_or(DEFAULT_PROVIDER_URL)
        .trim_end_matches('/')
        .to_string()
}
