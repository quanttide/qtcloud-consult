//! 量潮咨询云命令行工具：对着数据面看方案、改方案。

use clap::{Parser, Subcommand};
use qtcloud_consult_cli::{auth_url, client::Client, credentials, provider_url, solution};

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
    Get {
        /// id 或 name
        target: String,
    },

    /// 新建：文件是一条方案的 JSON
    Create {
        /// 方案文件，如 devops.json
        file: String,
    },

    /// 整条替换：文件就是替换后的完整方案
    Update {
        /// id 或 name
        target: String,
        /// 方案文件
        file: String,
    },

    /// 删除：只删这一条，子方案不跟着删
    Delete {
        /// id 或 name
        target: String,
    },
}

fn main() {
    let cli = Cli::parse();
    if let Err(error) = run(&cli) {
        eprintln!("{error}");
        std::process::exit(1);
    }
}

fn run(cli: &Cli) -> Result<(), qtcloud_consult_cli::Error> {
    let base = provider_url(cli.provider.as_deref());

    let Command::Solution { command } = &cli.command;
    match command {
        SolutionCommand::List { parent } => {
            // 读公开：不取令牌，没登录也能看清单
            let client = Client::new(&base, None);
            let mut list = client.list(parent.as_deref())?;
            list.sort_by(|a, b| a.name.cmp(&b.name));
            if list.is_empty() {
                match parent {
                    Some(parent) => println!("没有 parent={parent} 的方案"),
                    None => println!("数据面上还没有方案"),
                }
                return Ok(());
            }
            println!("{} 条方案（{}）", list.len(), base);
            for sol in list {
                match &sol.parent {
                    Some(parent) => {
                        println!("  {} — {}（子方案，父：{}）", sol.name, sol.title, parent)
                    }
                    None => println!("  {} — {}", sol.name, sol.title),
                }
            }
            Ok(())
        }
        SolutionCommand::Get { target } => {
            // 读公开：认目标不带令牌
            let client = Client::new(&base, None);
            let sol = client.resolve(target)?;
            println!("id:          {}", sol.id);
            println!("name:        {}", sol.name);
            if let Some(parent) = &sol.parent {
                println!("parent:      {parent}");
            }
            println!("title:       {}", sol.title);
            println!("description: {}", sol.description);
            println!();
            println!("{}", sol.content);
            Ok(())
        }
        SolutionCommand::Create { file } => {
            // 写在数据面上要有身份：先取令牌，取不到直接报错，不发注定 401 的请求
            let client = authed(cli, &base)?;
            let sol = solution::read(file)?;
            let created = client.create(&sol)?;
            println!("已新建 {}（{}）", created.name, created.id);
            Ok(())
        }
        SolutionCommand::Update { target, file } => {
            let client = authed(cli, &base)?;
            let existing = client.resolve(target)?;
            let mut sol = solution::read(file)?;
            if !sol.id.is_empty() && sol.id != existing.id {
                return Err(qtcloud_consult_cli::Error::File {
                    path: file.clone(),
                    reason: format!("文件里的 id（{}）与目标（{}）不一致", sol.id, existing.id),
                });
            }
            // 目标是 id 的唯一来源：文件没带 id 就补上
            sol.id = existing.id;
            let updated = client.update(&sol)?;
            println!("已替换 {}（{}）", updated.name, updated.id);
            Ok(())
        }
        SolutionCommand::Delete { target } => {
            let client = authed(cli, &base)?;
            let existing = client.resolve(target)?;
            client.delete(&existing.id)?;
            println!("已删除 {}（{}）", existing.name, existing.id);
            Ok(())
        }
    }
}

/// 写操作的客户端：令牌从共享凭据文件按地址取，取不到直接报错。
fn authed(cli: &Cli, base: &str) -> Result<Client, qtcloud_consult_cli::Error> {
    let issuer = match &cli.auth {
        Some(url) if !url.trim().is_empty() => url.trim_end_matches('/').to_string(),
        _ => auth_url(),
    };
    let token = credentials::token(&issuer)?;
    Ok(Client::new(base, Some(token)))
}
