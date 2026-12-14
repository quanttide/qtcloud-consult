//! 量潮咨询云命令行工具的库入口：数据面仓储。
//!
//! 领域模型、定位行为与错误语义来自标准库 `quanttide-consult`；
//! 本库只提供数据面 `/solutions` 的 HTTP 仓储实现 [`HttpSolutionRepository`]，
//! CLI 与其它应用都通过它操作方案。

pub mod client;

pub use client::HttpSolutionRepository;

/// 数据面默认地址：生产网关。
pub const DEFAULT_PROVIDER_URL: &str = "https://api.quanttide.com/qtcloud-consult";
