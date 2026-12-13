//! 数据面客户端：provider 的 `/solutions` 五个动作里，CLI 用到三个。

use crate::bundle::Solution;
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

    /// 列全部方案。
    pub fn list(&self) -> Result<Vec<Solution>, Error> {
        let url = self.url("/solutions");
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
