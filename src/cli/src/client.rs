//! 数据面客户端：provider 的 `/solutions` 五个动作，CLI 全用上。

use crate::solution::Solution;
use crate::Error;

/// 一个数据面：基址 + 写操作要用的令牌。
///
/// 令牌只在写的时候用；读公开，不带。
pub struct Client {
    base: String,
    token: Option<String>,
}

impl Client {
    pub fn new(base: &str, token: Option<String>) -> Self {
        Self {
            base: base.trim_end_matches('/').to_string(),
            token,
        }
    }

    /// 带令牌的请求：没令牌就直接说清楚，别发一个注定 401 的请求。
    fn authorized(&self, request: ureq::Request) -> Result<ureq::Request, Error> {
        match &self.token {
            Some(token) => Ok(request.set("Authorization", &format!("Bearer {token}"))),
            None => Err(Error::Credentials {
                path: crate::credentials::path().display().to_string(),
                reason: "写操作要登录身份云".to_string(),
            }),
        }
    }

    fn url(&self, path: &str) -> String {
        format!("{}{}", self.base, path)
    }

    /// 列全部方案；`parent` 给了就精确过滤。
    pub fn list(&self, parent: Option<&str>) -> Result<Vec<Solution>, Error> {
        let mut url = self.url("/solutions");
        if let Some(parent) = parent {
            url.push_str("?parent=");
            url.push_str(&percent_encode(parent));
        }
        let resp = ureq::get(&url)
            .call()
            .map_err(|err| Self::transport(&url, err))?;
        resp.into_json::<Vec<Solution>>()
            .map_err(|err| Error::Decode(err.to_string()))
    }

    /// 取一条：不存在回 `Ok(None)`，其余错误照报——「读不到」不伪装成「没有」。
    pub fn get(&self, id: &str) -> Result<Option<Solution>, Error> {
        let url = self.url(&format!("/solutions/{id}"));
        match ureq::get(&url).call() {
            Ok(resp) => resp
                .into_json::<Solution>()
                .map(Some)
                .map_err(|err| Error::Decode(err.to_string())),
            Err(ureq::Error::Status(404, _)) => Ok(None),
            Err(err) => Err(Self::transport(&url, err)),
        }
    }

    /// 认目标：是 UUID 形状就按 id 查，否则按 name 查（name 是方案的唯一标识）。
    pub fn resolve(&self, target: &str) -> Result<Solution, Error> {
        if looks_like_uuid(target) {
            return self
                .get(target)?
                .ok_or_else(|| Error::NotFound(target.to_string()));
        }
        let matches: Vec<Solution> = self
            .list(None)?
            .into_iter()
            .filter(|sol| sol.name == target)
            .collect();
        match matches.as_slice() {
            [] => Err(Error::NotFound(target.to_string())),
            [one] => Ok(one.clone()),
            many => Err(Error::Ambiguous(target.to_string(), many.len())),
        }
    }

    /// 新建。
    pub fn create(&self, sol: &Solution) -> Result<Solution, Error> {
        let url = self.url("/solutions");
        let resp = self
            .authorized(ureq::post(&url))?
            .send_json(sol)
            .map_err(|err| Self::transport(&url, err))?;
        resp.into_json::<Solution>()
            .map_err(|err| Error::Decode(err.to_string()))
    }

    /// 整条替换。
    pub fn update(&self, sol: &Solution) -> Result<Solution, Error> {
        let url = self.url(&format!("/solutions/{}", sol.id));
        let resp = self
            .authorized(ureq::put(&url))?
            .send_json(sol)
            .map_err(|err| Self::transport(&url, err))?;
        resp.into_json::<Solution>()
            .map_err(|err| Error::Decode(err.to_string()))
    }

    /// 删除。
    pub fn delete(&self, id: &str) -> Result<(), Error> {
        let url = self.url(&format!("/solutions/{id}"));
        self.authorized(ureq::delete(&url))?
            .call()
            .map_err(|err| Self::transport(&url, err))?;
        Ok(())
    }

    fn transport(url: &str, err: ureq::Error) -> Error {
        match err {
            // 4xx/5xx 是数据面的回答，不是网络问题：把状态码与正文原样报出来
            ureq::Error::Status(status, resp) => {
                let body = resp.into_string().unwrap_or_default();
                Error::Response { status, body }
            }
            other => Error::Provider {
                url: url.to_string(),
                reason: other.to_string(),
            },
        }
    }
}

/// 是不是 UUID 形状：36 字符，8-4-4-4-12 段。只管形状，不管语义。
fn looks_like_uuid(target: &str) -> bool {
    let bytes = target.as_bytes();
    bytes.len() == 36
        && bytes.iter().enumerate().all(|(i, b)| match i {
            8 | 13 | 18 | 23 => *b == b'-',
            _ => b.is_ascii_hexdigit(),
        })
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
    fn uuid_shape_is_recognized() {
        assert!(looks_like_uuid("75439bbd-6949-40b3-955c-c9ded90be30c"));
    }

    #[test]
    fn names_are_not_uuids() {
        assert!(!looks_like_uuid("software-engineering"));
        assert!(!looks_like_uuid("75439bbd694940b3955cc9ded90be30c"));
        assert!(!looks_like_uuid("75439bbd-6949-40b3-955c-c9ded90be30g"));
        assert!(!looks_like_uuid(""));
    }

    #[test]
    fn encodes_parent_filter() {
        assert_eq!(
            percent_encode("software-engineering"),
            "software-engineering"
        );
        assert_eq!(percent_encode("a b&c"), "a%20b%26c");
    }
}
