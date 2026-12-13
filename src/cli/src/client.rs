//! 数据面客户端：provider 的 `/solutions` 五个动作里，CLI 用到三个。

use crate::bundle::Solution;
use crate::Error;

/// 一个数据面：只有基址，不藏状态。
pub struct Client {
    base: String,
}

impl Client {
    pub fn new(base: &str) -> Self {
        Self {
            base: base.trim_end_matches('/').to_string(),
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
        let resp = ureq::post(&url)
            .send_json(sol)
            .map_err(|err| Self::transport(&url, err))?;
        resp.into_json::<Solution>()
            .map_err(|err| Error::Decode(err.to_string()))
    }

    /// 整条替换。
    pub fn update(&self, sol: &Solution) -> Result<Solution, Error> {
        let url = self.url(&format!("/solutions/{}", sol.id));
        let resp = ureq::put(&url)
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
