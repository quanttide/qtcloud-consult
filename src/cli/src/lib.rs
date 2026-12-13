//! 量潮咨询云命令行工具。
//!
//! 分工与 qtcloud-read 一致：CLI 是人手里的那一端——读 lite 的本地清单，
//! 对着数据面做事；provider 只负责存取，不判断哪条该上架。

pub mod bundle;
pub mod client;
pub mod credentials;
pub mod plan;

use thiserror::Error;

/// 数据面地址：默认走生产网关，本地开发用 `--provider http://localhost:8080` 改。
pub const DEFAULT_PROVIDER_URL: &str = "https://api.quanttide.com/qtcloud-consult";

#[derive(Debug, Error)]
pub enum Error {
    #[error("读清单失败：{path}：{reason}")]
    Bundle { path: String, reason: String },

    #[error("连不上数据面 {url}：{reason}")]
    Provider { url: String, reason: String },

    #[error("数据面回了 {status}：{body}")]
    Response { status: u16, body: String },

    #[error("数据面给的清单读不出来：{0}")]
    Decode(String),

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
