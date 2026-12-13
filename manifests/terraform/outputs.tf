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
