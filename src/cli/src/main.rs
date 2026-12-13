//! 量潮咨询云命令行工具：读 lite 的清单，推到数据面。

use clap::{Parser, Subcommand};
use qtcloud_consult_cli::{bundle, client::Client, plan, provider_url};

#[derive(Parser)]
#[command(name = "qtcloud-consult", about = "量潮咨询云命令行工具", version)]
struct Cli {
    /// 数据面地址（provider）
    #[arg(long, global = true, env = "QTCLOUD_CONSULT_PROVIDER_URL")]
    provider: Option<String>,

    #[command(subcommand)]
    command: Command,
}

#[derive(Subcommand)]
enum Command {
    /// 看数据面上已上架的方案
    List,

    /// 把 lite 的清单推到数据面：没有的新建，变了的替换，一样的不动
    Publish {
        /// 清单文件，通常是 src/lite/src/data/solutions.json
        file: String,

        /// 只算不写：先看这一趟会动哪几条
        #[arg(long)]
        dry_run: bool,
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
    let client = Client::new(&base);

    match &cli.command {
        Command::List => {
            let mut list = client.list()?;
            list.sort_by(|a, b| a.name.cmp(&b.name));
            if list.is_empty() {
                println!("数据面上还没有方案");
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
        Command::Publish { file, dry_run } => {
            let loaded = bundle::read(file)?;
            let local: Vec<_> = loaded.ordered().into_iter().cloned().collect();
            let remote = plan::index(client.list()?);
            let actions = plan::plan(&local, &remote);

            println!(
                "清单 {} 条，数据面 {} 条（{}）",
                local.len(),
                remote.len(),
                base
            );
            for action in &actions {
                println!("  {}", action.describe());
            }
            if *dry_run {
                println!("只算不写（--dry-run）");
                return Ok(());
            }

            let mut created = 0;
            let mut updated = 0;
            for action in actions {
                match action {
                    plan::Action::Create(sol) => {
                        client.create(&sol)?;
                        created += 1;
                    }
                    plan::Action::Update(sol) => {
                        client.update(&sol)?;
                        updated += 1;
                    }
                    plan::Action::Unchanged(_) => {}
                }
            }
            println!("上架完成：新建 {created} 条，替换 {updated} 条");
            Ok(())
        }
    }
}
