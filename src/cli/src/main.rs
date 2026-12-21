//! 量潮咨询云命令行工具：对着数据面看方案、改方案，看团队成员的咨询并回答。

mod credentials;

use std::fmt;
use std::process::ExitCode;

use clap::{Parser, Subcommand};
use qtcloud_consult::consultation::{self, ConsultationCommand, HttpConsultationRepository};
use qtcloud_consult::{HttpSolutionRepository, DEFAULT_PROVIDER_URL};
use quanttide_consult::cli::{execute, SolutionCommand};

/// 数据面地址：`--provider` / `QTCLOUD_CONSULT_PROVIDER_URL` 优先，默认生产网关。
fn provider_url(explicit: Option<&str>) -> String {
    explicit
        .map(str::trim)
        .filter(|s| !s.is_empty())
        .unwrap_or(DEFAULT_PROVIDER_URL)
        .trim_end_matches('/')
        .to_string()
}

/// 身份云地址：`--auth` / `QTCLOUD_CONSULT_AUTH_URL` 优先，须与登录时用的地址一致。
fn auth_url(explicit: Option<&str>) -> String {
    explicit
        .map(str::trim)
        .filter(|s| !s.is_empty())
        .unwrap_or("https://api.quanttide.com/qtcloud-auth")
        .trim_end_matches('/')
        .to_string()
}

#[derive(Parser)]
#[command(name = "qtcloud-consult", about = "量潮咨询云命令行工具", version)]
struct Cli {
    /// 数据面地址（provider）
    #[arg(long, global = true, env = "QTCLOUD_CONSULT_PROVIDER_URL")]
    provider: Option<String>,

    /// 令牌所属的身份云地址，须与登录时用的地址一致
    #[arg(long, global = true, env = "QTCLOUD_CONSULT_AUTH_URL")]
    auth: Option<String>,

    #[command(subcommand)]
    command: Command,
}

#[derive(Subcommand)]
enum Command {
    /// 方案：列清单、看一条、新建、整条替换、删除
    Solution {
        #[command(subcommand)]
        command: SolutionCommand,
    },

    /// 咨询：查看团队成员的咨询问题并回答
    Consultation {
        #[command(subcommand)]
        command: ConsultationCommand,
    },
}

/// 咨询写操作才要登录令牌；`list` / `get` 读公开。
fn consultation_needs_token(command: &ConsultationCommand) -> bool {
    matches!(
        command,
        ConsultationCommand::Create { .. }
            | ConsultationCommand::Reply { .. }
            | ConsultationCommand::Adopt { .. }
            | ConsultationCommand::Steps { .. }
            | ConsultationCommand::Check { .. }
            | ConsultationCommand::Deliver { .. }
            | ConsultationCommand::Feedback { .. }
            | ConsultationCommand::Delete { .. }
    )
}

#[derive(Debug)]
struct CredentialError {
    path: String,
    reason: String,
}

impl fmt::Display for CredentialError {
    fn fmt(&self, f: &mut fmt::Formatter<'_>) -> fmt::Result {
        write!(f, "取令牌失败：{}：{}", self.path, self.reason)
    }
}

fn main() -> ExitCode {
    let cli = Cli::parse();
    let base = provider_url(cli.provider.as_deref());
    let issuer = auth_url(cli.auth.as_deref());

    let needs_token = match &cli.command {
        Command::Solution { command } => matches!(
            command,
            SolutionCommand::Create { .. }
                | SolutionCommand::Update { .. }
                | SolutionCommand::Delete { .. }
        ),
        Command::Consultation { command } => consultation_needs_token(command),
    };
    let token = if needs_token {
        match credentials::token(&issuer) {
            Ok(token) => Some(token),
            Err(error) => {
                eprintln!("{error}");
                return ExitCode::FAILURE;
            }
        }
    } else {
        None
    };

    match &cli.command {
        Command::Solution { command } => {
            let repository = HttpSolutionRepository::new(&base, token);
            execute(command, &repository, &base)
        }
        Command::Consultation { command } => {
            let consultations = HttpConsultationRepository::new(&base, token.clone());
            let solutions = HttpSolutionRepository::new(&base, token);
            consultation::execute(command, &consultations, &solutions, &base)
        }
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn consultation_reads_need_no_token() {
        assert!(!consultation_needs_token(&ConsultationCommand::List {
            status: None,
            solution: None,
            owner: None,
            urgent: None,
        }));
        assert!(!consultation_needs_token(&ConsultationCommand::Get {
            id: "x".to_string(),
        }));
    }

    #[test]
    fn consultation_writes_need_token() {
        assert!(consultation_needs_token(&ConsultationCommand::Reply {
            id: "x".to_string(),
            text: "答复".to_string(),
        }));
        assert!(consultation_needs_token(&ConsultationCommand::Feedback {
            id: "x".to_string(),
            result: "resolved".to_string(),
            note: None,
            proof: None,
        }));
        assert!(consultation_needs_token(&ConsultationCommand::Delete {
            id: "x".to_string(),
        }));
        assert!(consultation_needs_token(&ConsultationCommand::Steps {
            id: "x".to_string(),
            file: std::path::PathBuf::from("steps.txt"),
        }));
    }
}
