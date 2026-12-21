//! 咨询命令：查看团队成员的咨询并回答。
//!
//! 标准库 `quanttide-consult` 的 `Consultation` 还没有 `steps` 字段；
//! 这里保留同口径的本地模型与 HTTP 仓储，补上「本单实施步骤」，
//! 并在 `adopt` 时从方案 `## 处方` 的编号步骤生成初始清单。

use std::collections::BTreeMap;
use std::fmt;
use std::path::PathBuf;
use std::process::ExitCode;
use std::sync::{Arc, Mutex};

use clap::Subcommand;
use quanttide_consult::{ConsultationFeedback, ConsultationStatus, Solution, SolutionRepository};
use serde::{Deserialize, Serialize};

/// consultation 子树的命令定义：查看团队成员的咨询并回答。
#[derive(Debug, Clone, Subcommand)]
pub enum ConsultationCommand {
    /// 列咨询单（读公开）
    List {
        /// 只看某个状态：pending / in_progress / verifying / resolved
        #[arg(long)]
        status: Option<String>,
        /// 只看关联某方案的咨询
        #[arg(long)]
        solution: Option<String>,
        /// 只看某位提问人的咨询
        #[arg(long)]
        owner: Option<String>,
        /// 只看是否阻塞工作：true / false
        #[arg(long)]
        urgent: Option<bool>,
    },

    /// 看一条咨询单
    Get { id: String },

    /// 新建咨询单：文件是一条咨询单 JSON（要登录）
    Create { file: PathBuf },

    /// 直接答复：写答复进交付并进入待验证
    Reply {
        id: String,
        /// 答复正文
        #[arg(long)]
        text: String,
    },

    /// 采用方案并开始实施：按方案处方生成实施清单
    Adopt {
        id: String,
        /// 方案 name（必须已存在）
        #[arg(long)]
        solution: String,
    },

    /// 改写本单的实施清单：文件里一行一步（要登录）
    Steps { id: String, file: PathBuf },

    /// 勾选或取消实施步骤（从 1 开始计数）
    Check {
        id: String,
        /// 第几步（1 起始）
        #[arg(long)]
        step: usize,
        /// 取消勾选
        #[arg(long)]
        undo: bool,
    },

    /// 提交交付物并进入待验证
    Deliver {
        id: String,
        /// 交付物说明或资料链接
        #[arg(long)]
        text: String,
    },

    /// 提交效果反馈：resolved / partial / unresolved
    Feedback {
        id: String,
        /// 反馈结果：resolved / partial / unresolved
        #[arg(long)]
        result: String,
        /// 试用前后有什么变化
        #[arg(long)]
        note: Option<String>,
        /// 验证记录或链接
        #[arg(long)]
        proof: Option<String>,
    },

    /// 删除一条咨询（要登录）
    Delete { id: String },
}

/// 一条咨询单：字段口径与 provider 一致，多出本单的实施步骤。
#[derive(Debug, Clone, Serialize, Deserialize, Default)]
pub struct Consultation {
    /// 咨询标识，UUID。
    #[serde(default)]
    pub id: String,
    /// 卡在哪里。
    #[serde(default)]
    pub question: String,
    /// 希望有什么改善。
    #[serde(default)]
    pub hope: String,
    /// 补充背景或资料。
    #[serde(default)]
    pub background: String,
    /// 当前阶段。
    #[serde(default)]
    pub status: ConsultationStatus,
    /// 关联方案的 `name`；未关联为空串。
    #[serde(default)]
    pub solution: String,
    /// 提问人 / 负责人。
    #[serde(default)]
    pub owner: String,
    /// 是否阻塞当前工作。
    #[serde(default)]
    pub urgent: bool,
    /// 顾问直接答复。
    #[serde(default)]
    pub reply: String,
    /// 实施步骤勾选，与 `steps` 一一对应。
    #[serde(default)]
    pub checks: Vec<bool>,
    /// 本单的实施步骤：针对这条问题从方案处方裁剪出的具体动作。
    #[serde(default)]
    pub steps: Vec<String>,
    /// 交付物说明或资料链接。
    #[serde(default)]
    pub delivery: String,
    /// 实施反馈列表。
    #[serde(default)]
    pub feedback: Vec<ConsultationFeedback>,
}

/// 咨询单查询条件。
struct ConsultationFilter {
    status: Option<ConsultationStatus>,
    solution: Option<String>,
    owner: Option<String>,
    urgent: Option<bool>,
}

#[derive(Debug)]
enum RepoError {
    Rejected {
        status: Option<u16>,
        message: String,
    },
    Unavailable {
        message: String,
    },
    NotFound {
        id: String,
    },
}

impl fmt::Display for RepoError {
    fn fmt(&self, f: &mut fmt::Formatter<'_>) -> fmt::Result {
        match self {
            RepoError::Rejected {
                status: Some(status),
                message,
            } => write!(f, "服务端回了 {status}：{message}"),
            RepoError::Rejected {
                status: None,
                message,
            } => write!(f, "{message}"),
            RepoError::Unavailable { message } => write!(f, "数据面连不上：{message}"),
            RepoError::NotFound { id } => write!(f, "没有咨询：{id}"),
        }
    }
}

#[derive(Debug)]
struct CliError(String);

impl fmt::Display for CliError {
    fn fmt(&self, f: &mut fmt::Formatter<'_>) -> fmt::Result {
        f.write_str(&self.0)
    }
}

impl From<RepoError> for CliError {
    fn from(value: RepoError) -> Self {
        CliError(value.to_string())
    }
}

/// 咨询单的 HTTP 仓储：对着 provider `/consultations` 五动词，保留 ETag。
pub struct HttpConsultationRepository {
    base: String,
    token: Option<String>,
    etags: Arc<Mutex<BTreeMap<String, String>>>,
}

impl HttpConsultationRepository {
    /// `base` 是数据面基址，尾部斜杠会去掉；`token` 只用于写操作。
    pub fn new(base: impl Into<String>, token: Option<String>) -> Self {
        Self {
            base: base.into().trim_end_matches('/').to_string(),
            token,
            etags: Arc::new(Mutex::new(BTreeMap::new())),
        }
    }

    fn authorized(&self, request: ureq::Request) -> Result<ureq::Request, RepoError> {
        match &self.token {
            Some(token) => Ok(request.set("Authorization", &format!("Bearer {token}"))),
            None => Err(RepoError::Rejected {
                status: None,
                message: "写操作要登录身份云".to_string(),
            }),
        }
    }

    fn url(&self, path: &str) -> String {
        format!("{}{}", self.base, path)
    }

    fn transport(&self, err: ureq::Error) -> RepoError {
        match err {
            ureq::Error::Status(status, resp) => {
                let body = resp.into_string().unwrap_or_default();
                RepoError::Rejected {
                    status: Some(status),
                    message: provider_message(&body),
                }
            }
            other => RepoError::Unavailable {
                message: other.to_string(),
            },
        }
    }

    fn remember_etag(&self, id: &str, etag: Option<&str>) {
        let mut etags = self.etags.lock().unwrap();
        match etag {
            Some(value) if !value.is_empty() => {
                etags.insert(id.to_string(), value.to_string());
            }
            _ => {
                etags.remove(id);
            }
        }
    }

    fn decode_list(resp: ureq::Response) -> Result<Vec<Consultation>, RepoError> {
        resp.into_json::<Vec<Consultation>>()
            .map_err(|err| RepoError::Unavailable {
                message: format!("数据面给的咨询清单读不出来：{err}"),
            })
    }

    fn decode_one(resp: ureq::Response) -> Result<Consultation, RepoError> {
        resp.into_json::<Consultation>()
            .map_err(|err| RepoError::Unavailable {
                message: format!("数据面给的咨询读不出来：{err}"),
            })
    }

    fn take_etag(resp: &ureq::Response) -> Option<String> {
        resp.header("ETag")
            .filter(|value| !value.is_empty())
            .map(str::to_string)
    }

    fn list(&self, filter: &ConsultationFilter) -> Result<Vec<Consultation>, RepoError> {
        let mut params: Vec<String> = Vec::new();
        if let Some(status) = filter.status {
            params.push(format!("status={}", status.as_str()));
        }
        if let Some(solution) = &filter.solution {
            params.push(format!("solution={}", percent_encode(solution)));
        }
        if let Some(owner) = &filter.owner {
            params.push(format!("owner={}", percent_encode(owner)));
        }
        if let Some(urgent) = filter.urgent {
            params.push(format!("urgent={urgent}"));
        }
        let mut url = self.url("/consultations");
        if !params.is_empty() {
            url.push('?');
            url.push_str(&params.join("&"));
        }
        let resp = ureq::get(&url).call().map_err(|err| self.transport(err))?;
        Self::decode_list(resp)
    }

    fn get(&self, id: &str) -> Result<Option<Consultation>, RepoError> {
        let url = self.url(&format!("/consultations/{id}"));
        match ureq::get(&url).call() {
            Ok(resp) => {
                let etag = Self::take_etag(&resp);
                self.remember_etag(id, etag.as_deref());
                Self::decode_one(resp).map(Some)
            }
            Err(ureq::Error::Status(404, _)) => Ok(None),
            Err(err) => Err(self.transport(err)),
        }
    }

    fn create(&self, consultation: &Consultation) -> Result<Consultation, RepoError> {
        let url = self.url("/consultations");
        let resp = self
            .authorized(ureq::post(&url))?
            .send_json(consultation)
            .map_err(|err| self.transport(err))?;
        let etag = Self::take_etag(&resp);
        let created = Self::decode_one(resp)?;
        self.remember_etag(&created.id, etag.as_deref());
        Ok(created)
    }

    fn update(&self, id: &str, consultation: &Consultation) -> Result<Consultation, RepoError> {
        let url = self.url(&format!("/consultations/{id}"));
        let mut payload = consultation.clone();
        payload.id = id.to_string();
        let etag = self.etags.lock().unwrap().get(id).cloned();
        let mut request = self.authorized(ureq::put(&url))?;
        if let Some(etag) = etag {
            request = request.set("If-Match", &etag);
        }
        let resp = request.send_json(&payload).map_err(|err| match err {
            ureq::Error::Status(404, _) => RepoError::NotFound { id: id.to_string() },
            other => self.transport(other),
        })?;
        let etag = Self::take_etag(&resp);
        let updated = Self::decode_one(resp)?;
        self.remember_etag(id, etag.as_deref());
        Ok(updated)
    }

    fn delete(&self, id: &str) -> Result<(), RepoError> {
        let url = self.url(&format!("/consultations/{id}"));
        match self.authorized(ureq::delete(&url))?.call() {
            Ok(_) => Ok(()),
            Err(ureq::Error::Status(404, _)) => Err(RepoError::NotFound { id: id.to_string() }),
            Err(err) => Err(self.transport(err)),
        }
    }
}

/// 执行 consultation 命令：输出打到标准输出，错误打到标准错误，运行失败退出码 1。
pub fn execute(
    command: &ConsultationCommand,
    consultations: &HttpConsultationRepository,
    solutions: &crate::HttpSolutionRepository,
    source: &str,
) -> ExitCode {
    match run(command, consultations, solutions, source) {
        Ok(()) => ExitCode::SUCCESS,
        Err(error) => {
            eprintln!("{error}");
            ExitCode::FAILURE
        }
    }
}

fn run(
    command: &ConsultationCommand,
    consultations: &HttpConsultationRepository,
    solutions: &crate::HttpSolutionRepository,
    source: &str,
) -> Result<(), CliError> {
    match command {
        ConsultationCommand::List {
            status,
            solution,
            owner,
            urgent,
        } => {
            let filter = ConsultationFilter {
                status: parse_status(status.as_deref())?,
                solution: solution.clone(),
                owner: owner.clone(),
                urgent: *urgent,
            };
            let mut list = consultations.list(&filter)?;
            list.sort_by(|a, b| a.status.cmp(&b.status).then_with(|| a.id.cmp(&b.id)));
            if list.is_empty() {
                println!("没有匹配的咨询");
                return Ok(());
            }
            println!("{}", render_list(&list, source));
            Ok(())
        }
        ConsultationCommand::Get { id } => {
            let item = get_required(consultations, id)?;
            println!("{}", render_consultation(&item));
            Ok(())
        }
        ConsultationCommand::Create { file } => {
            let item = read_consultation(file)?;
            let created = consultations.create(&item)?;
            println!("{}", render_receipt("create", &created));
            Ok(())
        }
        ConsultationCommand::Reply { id, text } => {
            let mut item = get_required(consultations, id)?;
            item.status = ConsultationStatus::Verifying;
            item.solution.clear();
            item.reply = text.clone();
            item.delivery = text.clone();
            item.checks.clear();
            item.steps.clear();
            let saved = save(consultations, &item)?;
            println!("{}", render_receipt("reply", &saved));
            Ok(())
        }
        ConsultationCommand::Adopt { id, solution } => {
            let mut item = get_required(consultations, id)?;
            let picked = find_solution(solutions, solution)?;
            let steps = default_steps(&picked);
            item.status = ConsultationStatus::InProgress;
            item.solution = solution.clone();
            item.steps = steps.clone();
            item.checks = vec![false; steps.len()];
            item.delivery.clear();
            let saved = save(consultations, &item)?;
            println!("{}", render_receipt("adopt", &saved));
            Ok(())
        }
        ConsultationCommand::Steps { id, file } => {
            let mut item = get_required(consultations, id)?;
            if item.solution.is_empty() {
                return Err(CliError("咨询还没有关联方案，不能设置实施清单".to_string()));
            }
            let steps = read_steps(file)?;
            item.checks = (0..steps.len())
                .map(|index| item.checks.get(index).copied().unwrap_or(false))
                .collect();
            item.steps = steps;
            let saved = save(consultations, &item)?;
            println!("{}", render_receipt("steps", &saved));
            Ok(())
        }
        ConsultationCommand::Check { id, step, undo } => {
            let mut item = get_required(consultations, id)?;
            if *step == 0 {
                return Err(CliError("步骤从 1 开始计数".to_string()));
            }
            let count = step_count(&item, solutions)?;
            if *step > count {
                return Err(CliError(format!("步骤超出范围：共 {count} 步")));
            }
            item.checks.resize(count, false);
            item.checks[step - 1] = !undo;
            let saved = save(consultations, &item)?;
            println!("{}", render_receipt("check", &saved));
            Ok(())
        }
        ConsultationCommand::Deliver { id, text } => {
            let mut item = get_required(consultations, id)?;
            if item.checks.iter().any(|done| !done) {
                return Err(CliError("还有步骤未勾选，不能提交交付物".to_string()));
            }
            item.status = ConsultationStatus::Verifying;
            item.delivery = text.clone();
            let saved = save(consultations, &item)?;
            println!("{}", render_receipt("deliver", &saved));
            Ok(())
        }
        ConsultationCommand::Feedback {
            id,
            result,
            note,
            proof,
        } => {
            let mut item = get_required(consultations, id)?;
            if !matches!(result.as_str(), "resolved" | "partial" | "unresolved") {
                return Err(CliError(
                    "result 只能是 resolved / partial / unresolved".to_string(),
                ));
            }
            item.status = if result == "resolved" {
                ConsultationStatus::Resolved
            } else {
                ConsultationStatus::Pending
            };
            item.feedback.push(ConsultationFeedback {
                result: result.clone(),
                note: note.clone().unwrap_or_default(),
                proof: proof.clone().unwrap_or_default(),
                author: String::new(),
            });
            let saved = save(consultations, &item)?;
            println!("{}", render_receipt("feedback", &saved));
            Ok(())
        }
        ConsultationCommand::Delete { id } => {
            let item = get_required(consultations, id)?;
            consultations.delete(id)?;
            println!("{}", render_receipt("delete", &item));
            Ok(())
        }
    }
}

fn parse_status(raw: Option<&str>) -> Result<Option<ConsultationStatus>, CliError> {
    match raw {
        None => Ok(None),
        Some(value) => ConsultationStatus::parse(value).map(Some).ok_or_else(|| {
            CliError("status 只能是 pending / in_progress / verifying / resolved".to_string())
        }),
    }
}

fn get_required(
    consultations: &HttpConsultationRepository,
    id: &str,
) -> Result<Consultation, CliError> {
    consultations
        .get(id)?
        .ok_or_else(|| CliError(format!("没有咨询：{id}")))
}

fn save(
    consultations: &HttpConsultationRepository,
    item: &Consultation,
) -> Result<Consultation, CliError> {
    Ok(consultations.update(&item.id, item)?)
}

fn read_consultation(file: &PathBuf) -> Result<Consultation, CliError> {
    let text = std::fs::read_to_string(file)
        .map_err(|err| CliError(format!("读不到咨询文件 {}：{err}", file.display())))?;
    serde_json::from_str(&text).map_err(|err| CliError(format!("咨询文件不是合法 JSON：{err}")))
}

fn read_steps(file: &PathBuf) -> Result<Vec<String>, CliError> {
    let text = std::fs::read_to_string(file)
        .map_err(|err| CliError(format!("读不到步骤文件 {}：{err}", file.display())))?;
    Ok(text
        .lines()
        .map(str::trim)
        .filter(|line| !line.is_empty())
        .map(str::to_string)
        .collect())
}

fn find_solution(
    solutions: &crate::HttpSolutionRepository,
    name: &str,
) -> Result<Solution, CliError> {
    let list = solutions
        .list(None)
        .map_err(|err| CliError(format!("取方案清单失败：{err}")))?;
    let matches: Vec<Solution> = list.into_iter().filter(|item| item.name == name).collect();
    match matches.len() {
        0 => Err(CliError(format!("没有方案：{name}"))),
        1 => Ok(matches.into_iter().next().unwrap()),
        count => Err(CliError(format!("有 {count} 条同名方案：{name}"))),
    }
}

fn default_steps(solution: &Solution) -> Vec<String> {
    let steps = prescription_steps(&solution.content);
    if !steps.is_empty() {
        return steps;
    }
    quanttide_consult::criteria(&solution.content)
        .into_iter()
        .map(str::to_string)
        .collect()
}

fn step_count(
    item: &Consultation,
    solutions: &crate::HttpSolutionRepository,
) -> Result<usize, CliError> {
    if !item.steps.is_empty() {
        return Ok(item.steps.len());
    }
    if item.solution.is_empty() {
        return Err(CliError("咨询还没有关联方案".to_string()));
    }
    let solution = find_solution(solutions, &item.solution)?;
    Ok(quanttide_consult::criteria(&solution.content).len())
}

/// 从方案正文的 `## 处方` 里取编号步骤：一行一步，去掉 Markdown 加粗标记。
pub fn prescription_steps(content: &str) -> Vec<String> {
    let mut out = Vec::new();
    let mut in_prescription = false;
    for line in content.lines() {
        if let Some((level, title)) = parse_heading(line) {
            if level <= 2 {
                in_prescription = level == 2 && title == "处方";
            }
            continue;
        }
        if !in_prescription {
            continue;
        }
        let trimmed = line.trim();
        let Some(dot) = trimmed.find('.') else {
            continue;
        };
        if dot == 0 || !trimmed[..dot].bytes().all(|byte| byte.is_ascii_digit()) {
            continue;
        }
        let rest = &trimmed[dot + 1..];
        if !rest.starts_with(' ') && !rest.starts_with('\t') {
            continue;
        }
        let text = rest.trim().replace("**", "");
        if !text.is_empty() {
            out.push(text);
        }
    }
    out
}

fn parse_heading(line: &str) -> Option<(usize, &str)> {
    let trimmed = line.trim_start();
    if !trimmed.starts_with('#') {
        return None;
    }
    let level = trimmed.bytes().take_while(|byte| *byte == b'#').count();
    if level > 6 {
        return None;
    }
    let rest = &trimmed[level..];
    if !rest.is_empty() && !rest.starts_with(' ') && !rest.starts_with('\t') {
        return None;
    }
    Some((level, rest.trim()))
}

fn render_list(consultations: &[Consultation], source: &str) -> String {
    let mut out = format!("{} 条咨询（{}）", consultations.len(), source);
    for item in consultations {
        let mut line = format!("\n  [{}] {}", item.status.label(), item.question);
        if !item.owner.is_empty() {
            line.push_str(&format!(" — {}", item.owner));
        }
        if !item.solution.is_empty() {
            line.push_str(&format!(" · 方案 {}", item.solution));
        }
        if item.urgent {
            line.push_str("（阻塞工作）");
        }
        out.push_str(&line);
    }
    out
}

fn render_consultation(item: &Consultation) -> String {
    let mut out = format!(
        "id:          {}\nquestion:    {}\nhope:        {}\nbackground:  {}\nstatus:      {}（{}）\nowner:       {}\nurgent:      {}",
        item.id,
        item.question,
        item.hope,
        item.background,
        item.status.as_str(),
        item.status.label(),
        item.owner,
        item.urgent
    );
    if !item.solution.is_empty() {
        out.push_str(&format!("\nsolution:    {}", item.solution));
    }
    if !item.reply.is_empty() {
        out.push_str(&format!("\nreply:       {}", item.reply));
    }
    let total = item.checks.len().max(item.steps.len());
    if total > 0 {
        let checked = item.checks.iter().filter(|done| **done).count();
        out.push_str(&format!("\nchecks:      {checked}/{total}"));
        for index in 0..total {
            let done = item.checks.get(index).copied().unwrap_or(false);
            let label = item
                .steps
                .get(index)
                .cloned()
                .unwrap_or_else(|| format!("第 {} 步", index + 1));
            out.push_str(&format!("\n  [{}] {label}", if done { "x" } else { " " }));
        }
    }
    if !item.delivery.is_empty() {
        out.push_str(&format!("\ndelivery:    {}", item.delivery));
    }
    if !item.feedback.is_empty() {
        out.push_str("\nfeedback:");
        for feedback in &item.feedback {
            let result = if feedback.result.is_empty() {
                "未知结果"
            } else {
                feedback.result.as_str()
            };
            out.push_str(&format!("\n  - {result}"));
            if !feedback.author.is_empty() {
                out.push_str(&format!(" · {}", feedback.author));
            }
            if !feedback.note.is_empty() {
                out.push_str(&format!("：{}", feedback.note));
            }
            if !feedback.proof.is_empty() {
                out.push_str(&format!("（证据：{}）", feedback.proof));
            }
        }
    }
    out
}

fn render_receipt(action: &str, item: &Consultation) -> String {
    let verb = match action {
        "create" => "已新建",
        "reply" => "已答复",
        "adopt" => "已采用方案",
        "steps" => "已更新实施清单",
        "check" => "已更新勾选",
        "deliver" => "已提交交付物",
        "feedback" => "已提交反馈",
        "delete" => "已删除",
        other => other,
    };
    format!(
        "{verb} {}（{}，{}）",
        item.question,
        item.id,
        item.status.label()
    )
}

fn provider_message(body: &str) -> String {
    serde_json::from_str::<serde_json::Value>(body)
        .ok()
        .and_then(|value| {
            value
                .get("error")
                .and_then(|error| error.get("message"))
                .and_then(|message| message.as_str())
                .map(str::to_string)
        })
        .filter(|message| !message.is_empty())
        .unwrap_or_else(|| body.to_string())
}

/// 查询参数值的百分号编码：字母数字与 `-_.~` 之外一律转义。
fn percent_encode(value: &str) -> String {
    let mut out = String::with_capacity(value.len());
    for byte in value.bytes() {
        match byte {
            b'A'..=b'Z' | b'a'..=b'z' | b'0'..=b'9' | b'-' | b'_' | b'.' | b'~' => {
                out.push(byte as char)
            }
            _ => out.push_str(&format!("%{byte:02X}")),
        }
    }
    out
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn prescription_steps_reads_numbered_items_only() {
        let content = "## 处方\n\n1. **列职责**——写明交付物与入口\n2. 建入口\n\n### 边界\n\n- 不算步骤\n\n## 反馈\n\n1. 不算\n";
        assert_eq!(
            prescription_steps(content),
            vec!["列职责——写明交付物与入口", "建入口"]
        );
    }

    #[test]
    fn render_shows_step_text_and_falls_back_to_index() {
        let mut item = Consultation {
            id: "a".to_string(),
            question: "问题".to_string(),
            hope: "期望".to_string(),
            solution: "x".to_string(),
            checks: vec![true, false],
            steps: vec!["列职责".to_string()],
            ..Consultation::default()
        };
        let out = render_consultation(&item);
        assert!(out.contains("checks:      1/2"));
        assert!(out.contains("[x] 列职责"));
        assert!(out.contains("[ ] 第 2 步"));

        item.steps.clear();
        let legacy = render_consultation(&item);
        assert!(legacy.contains("[x] 第 1 步"));
        assert!(legacy.contains("[ ] 第 2 步"));
    }

    #[test]
    fn encodes_query_values() {
        assert_eq!(percent_encode("a b&c"), "a%20b%26c");
    }
}
