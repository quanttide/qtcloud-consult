//! 量潮咨询云命令行工具：对着数据面看方案、改方案。

mod credentials;

use std::fmt;
use std::process::ExitCode;

use clap::{Parser, Subcommand};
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

    let Command::Solution { command } = &cli.command;
    let token = if matches!(
        command,
        SolutionCommand::Create { .. }
            | SolutionCommand::Update { .. }
            | SolutionCommand::Delete { .. }
    ) {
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

    let repository = HttpSolutionRepository::new(&base, token);
    execute(command, &repository, &base)
}
