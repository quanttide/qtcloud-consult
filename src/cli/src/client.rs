//! 数据面仓储：HTTP 实现由标准库 `quanttide-consult` 的 `http` feature 提供。
//!
//! 本库保留 [`HttpSolutionRepository`] 这个公开路径，调用方不用改 import。

pub use quanttide_consult::http::{HttpConsultationRepository, HttpSolutionRepository};
