//! 量潮咨询云命令行工具的库入口：数据面仓储。
//!
//! 领域模型、定位行为与错误语义来自标准库 `quanttide-consult`；
//! HTTP 仓储 [`HttpSolutionRepository`] 也由标准库的 `http` feature 提供，
//! 本库保留符号路径与数据面默认地址 [`DEFAULT_PROVIDER_URL`]。

pub mod client;
pub mod consultation;

pub use client::{HttpConsultationRepository, HttpSolutionRepository};

/// 数据面默认地址：生产网关。
pub const DEFAULT_PROVIDER_URL: &str = "https://api.quanttide.com/qtcloud-consult";
