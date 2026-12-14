//! 量潮咨询云命令行工具：对着数据面看方案、改方案。

mod credentials;
mod solution;

use std::fmt;
use std::path::PathBuf;
use std::process::ExitCode;

use clap::{Parser, Subcommand};
use qtcloud_consult::{HttpSolutionRepository, DEFAULT_PROVIDER_URL};
use quanttide_consult::{
    resolve, ApplicationError, RepositoryError, Solution, SolutionRepository, Target,
    ValidationError,
};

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

#[derive(Subcommand)]
enum SolutionCommand {
    /// 列清单（读公开）
    List {
        /// 只看某个父方案下的子方案
        #[arg(long)]
        parent: Option<String>,
    },

    /// 看一条：id 或 name（读公开）
    Get { target: String },

    /// 新建：文件是一条方案的 JSON
    Create { file: PathBuf },

    /// 整条替换：文件就是替换后的完整方案
    Update { target: String, file: PathBuf },

    /// 删除：只删这一条
    Delete { target: String },
}

#[derive(Debug)]
enum CliError {
    Application(ApplicationError),
    File { path: String, reason: String },
    Credentials { path: String, reason: String },
}

impl fmt::Display for CliError {
    fn fmt(&self, f: &mut fmt::Formatter<'_>) -> fmt::Result {
        match self {
            Self::Application(error) => write!(f, "{error}"),
            Self::File { path, reason } => write!(f, "读方案文件失败：{path}：{reason}"),
            Self::Credentials { path, reason } => write!(f, "取令牌失败：{path}：{reason}"),
        }
    }
}

impl From<ApplicationError> for CliError {
    fn from(error: ApplicationError) -> Self {
        Self::Application(error)
    }
}

impl From<RepositoryError> for CliError {
    fn from(error: RepositoryError) -> Self {
        Self::Application(ApplicationError::from(error))
    }
}

fn main() -> ExitCode {
    let cli = Cli::parse();
    match run(&cli) {
        Ok(()) => ExitCode::SUCCESS,
        Err(error) => {
            eprintln!("{error}");
            ExitCode::FAILURE
        }
    }
}

fn run(cli: &Cli) -> Result<(), CliError> {
    let base = provider_url(cli.provider.as_deref());
    let issuer = auth_url(cli.auth.as_deref());

    let Command::Solution { command } = &cli.command;
    match command {
        SolutionCommand::List { parent } => {
            let repo = HttpSolutionRepository::new(&base, None);
            let mut list = repo.list(parent.as_deref())?;
            list.sort_by(|a, b| a.name.cmp(&b.name));
            if list.is_empty() {
                match parent {
                    Some(parent) => println!("没有 parent={parent} 的方案"),
                    None => println!("数据面上还没有方案"),
                }
                return Ok(());
            }
            println!("{}", render_list(&list, &base));
            Ok(())
        }
        SolutionCommand::Get { target } => {
            let repo = HttpSolutionRepository::new(&base, None);
            let sol = resolve(&repo, &Target::parse(target))?;
            println!("{}", render_solution(&sol));
            Ok(())
        }
        SolutionCommand::Create { file } => {
            let sol = solution::read(file)?;
            validate_new(&sol)?;
            let repo = authed(&base, &issuer)?;
            let created = repo.create(&sol)?;
            println!("{}", render_receipt("create", &created));
            Ok(())
        }
        SolutionCommand::Update { target, file } => {
            let sol = solution::read(file)?;
            let repo = authed(&base, &issuer)?;
            let existing = resolve(&repo, &Target::parse(target))?;
            let sol = with_target_id(sol, &existing)?;
            let updated = repo.update(&existing.id, &sol)?;
            println!("{}", render_receipt("update", &updated));
            Ok(())
        }
        SolutionCommand::Delete { target } => {
            let repo = authed(&base, &issuer)?;
            let existing = resolve(&repo, &Target::parse(target))?;
            repo.delete(&existing.id)?;
            println!("{}", render_receipt("delete", &existing));
            Ok(())
        }
    }
}

/// 写操作的仓储：令牌从共享凭据文件按地址取，取不到直接报错。
fn authed(base: &str, issuer: &str) -> Result<HttpSolutionRepository, CliError> {
    let token = credentials::token(issuer)?;
    Ok(HttpSolutionRepository::new(base, Some(token)))
}

/// 新建前校验：无 id 的输入由服务端生成 id，先把 id 补成合法 UUID 再走同一套领域校验。
fn validate_new(solution: &Solution) -> Result<(), CliError> {
    if solution.id.is_empty() {
        let mut probe = solution.clone();
        probe.id = "00000000-0000-4000-8000-000000000000".to_string();
        probe.validate().map_err(validation_error)
    } else {
        solution.validate().map_err(validation_error)
    }
}

/// 替换前按目标 id 对齐：文件 id 与目标一致才更新，不一致回校验错，缺 id 补目标 id。
fn with_target_id(mut solution: Solution, existing: &Solution) -> Result<Solution, CliError> {
    if !solution.id.is_empty() && solution.id != existing.id {
        return Err(validation_error(ValidationError(
            "文件里的 id 与目标不一致",
        )));
    }
    solution.id = existing.id.clone();
    solution.validate().map_err(validation_error)?;
    Ok(solution)
}

fn validation_error(error: ValidationError) -> CliError {
    CliError::Application(ApplicationError::Validation(error))
}

fn render_list(solutions: &[Solution], source: &str) -> String {
    let mut out = format!("{} 条方案（{}）", solutions.len(), source);
    for solution in solutions {
        match &solution.parent {
            Some(parent) => out.push_str(&format!(
                "\n  {} — {}（子方案，父：{}）",
                solution.name, solution.title, parent
            )),
            None => out.push_str(&format!("\n  {} — {}", solution.name, solution.title)),
        }
    }
    out
}

fn render_solution(solution: &Solution) -> String {
    let mut out = format!(
        "id:          {}\nname:        {}",
        solution.id, solution.name
    );
    if let Some(parent) = &solution.parent {
        out.push_str(&format!("\nparent:      {parent}"));
    }
    out.push_str(&format!(
        "\ntitle:       {}\ndescription: {}\n\n{}",
        solution.title, solution.description, solution.content
    ));
    out
}

fn render_receipt(action: &str, solution: &Solution) -> String {
    let verb = match action {
        "create" => "已新建",
        "update" => "已替换",
        "delete" => "已删除",
        other => other,
    };
    format!("{verb} {}（{}）", solution.name, solution.id)
}

#[cfg(test)]
mod tests {
    use super::*;

    const ID: &str = "6f1c2a9e-3b4d-4c8a-9e2f-7a5b1d3c6e8f";

    #[test]
    fn renders_list_with_parent_marker() {
        let solutions = vec![
            Solution::new(ID, "devops-engineering", "工程交付", "", "## 方案\n"),
            Solution::new(ID, "devops-engineering-delivery", "交付", "", "## 方案\n")
                .with_parent("devops-engineering"),
        ];

        let out = render_list(&solutions, "https://api.quanttide.com/qtcloud-consult");
        assert!(out.contains("2 条方案（https://api.quanttide.com/qtcloud-consult）"));
        assert!(out.contains("  devops-engineering — 工程交付"));
        assert!(
            out.contains("  devops-engineering-delivery — 交付（子方案，父：devops-engineering）")
        );
    }

    #[test]
    fn renders_solution_block_and_receipt() {
        let solution = Solution::new(ID, "vibe-coding", "AI 编程", "摘要", "## 方案\n");
        let out = render_solution(&solution);
        assert!(out.contains(&format!("id:          {ID}")));
        assert!(out.contains("name:        vibe-coding"));
        assert!(!out.contains("parent:"));
        assert!(out.ends_with("## 方案\n"));
        assert_eq!(
            render_receipt("create", &solution),
            format!("已新建 vibe-coding（{ID}）")
        );
    }

    #[test]
    fn update_requires_matching_ids_and_fills_missing_id() {
        let existing = Solution::new(ID, "vibe-coding", "AI 编程", "摘要", "## 方案\n");

        let mut other = existing.clone();
        other.id = "857b440a-6949-40b3-955c-c9ded90be30c".to_string();
        assert!(with_target_id(other, &existing).is_err());

        let mut missing = existing.clone();
        missing.id = String::new();
        let aligned = with_target_id(missing, &existing).unwrap();
        assert_eq!(aligned.id, ID);
    }

    #[test]
    fn create_allows_missing_id_and_checks_domain_rules() {
        let mut solution = Solution::new("", "vibe-coding", "AI 编程", "摘要", "## 方案\n");
        assert!(validate_new(&solution).is_ok());

        solution.title = String::new();
        assert!(validate_new(&solution).is_err());
    }
}
