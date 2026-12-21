output "fc_function_name" {
  description = "函数计算函数名"
  value       = alicloud_fcv3_function.this.function_name
}

output "fc_http_url" {
  description = "FC HTTP 触发器公网地址（系统级 API 网关接入前的直连入口）"
  value       = try(alicloud_fcv3_trigger.http.http_trigger[0].url_internet, "尚未创建")
}

output "data_bucket" {
  description = "provider 运行时数据桶（solutions 数据正本所在）"
  value       = alicloud_oss_bucket.data.bucket
}

output "site_bucket" {
  description = "对外展示站 site 站点桶"
  value       = alicloud_oss_bucket.site.bucket
}

output "site_cdn_domain" {
  description = "对外展示站 site 的 CDN 加速域名"
  value       = alicloud_cdn_domain_new.site.domain_name
}

output "studio_bucket" {
  description = "Studio Web 站点桶"
  value       = alicloud_oss_bucket.studio.bucket
}

output "studio_cdn_domain" {
  description = "Studio Web 的 CDN 加速域名"
  value       = alicloud_cdn_domain_new.studio.domain_name
}

# API 网关（传统网关组 qtcloud，路由手动配置；此处仅留审计记录）
#
# 网关只认已声明的「方法 + 路径」，路由不在 terraform state 里——改路由走
# `aliyun cloudapi create-api` / `deploy-api`。判读用三层 curl：
# 网关头 I404NF = 没建映射；`404 page not found` = 到了服务但路由表里没有；
# 401 且 body 是业务 JSON = 网关放行、卡在身份校验。
output "apigateway_domain" {
  description = "API 网关自定义域名 + 产品路由前缀"
  value       = "https://api.quanttide.com/qtcloud-consult"
}

output "apigateway_apis" {
  description = "已接入网关的 API 清单（API 名 → 请求方法 + 请求路由 → 回源路径）"
  value = [
    "qtcloud-consult-healthz → GET /qtcloud-consult/healthz → /healthz",
    "qtcloud-consult-version → GET /qtcloud-consult/version → /version",
    "qtcloud-consult-solutions → GET /qtcloud-consult/solutions → /solutions",
    "qtcloud-consult-solution-post → POST /qtcloud-consult/solutions → /solutions",
    "qtcloud-consult-solution → GET /qtcloud-consult/solutions/{id} → /solutions/{id}",
    "qtcloud-consult-solution-put → PUT /qtcloud-consult/solutions/{id} → /solutions/{id}",
    "qtcloud-consult-solution-delete → DELETE /qtcloud-consult/solutions/{id} → /solutions/{id}",
    "qtcloud-consult-consultations → GET /qtcloud-consult/consultations → /consultations",
    "qtcloud-consult-consultation-post → POST /qtcloud-consult/consultations → /consultations",
    "qtcloud-consult-consultation → GET /qtcloud-consult/consultations/{id} → /consultations/{id}",
    "qtcloud-consult-consultation-put → PUT /qtcloud-consult/consultations/{id} → /consultations/{id}",
    "qtcloud-consult-consultation-delete → DELETE /qtcloud-consult/consultations/{id} → /consultations/{id}",
  ]
}
