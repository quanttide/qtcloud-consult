variable "region" {
  description = "阿里云地域"
  type        = string
  default     = "cn-hangzhou"
}

variable "project" {
  description = "项目名（资源命名前缀）"
  type        = string
  default     = "qtcloud-consult"
}

variable "environment" {
  description = "环境：dev / prod"
  type        = string
  default     = "prod"
}

variable "image" {
  description = "FC 容器镜像（ACR 地址）。由 CI 注入，实例地址属敏感信息不写默认值"
  type        = string
}

variable "oss_data_bucket" {
  description = "provider 运行时数据桶（私有；门店的方案清单就落在这里的对象 solutions.json）"
  type        = string
  default     = "qtcloud-consult-provider"
}

variable "oss_site_bucket" {
  description = "对外展示站 site 站点桶名（OSS 全局唯一；可覆盖，默认 qtcloud-consult-site）"
  type        = string
  default     = "qtcloud-consult-site"
}

variable "oss_studio_bucket" {
  description = "Studio Web 站点桶名（OSS 全局唯一；可覆盖，默认 qtcloud-consult-studio）"
  type        = string
  default     = "qtcloud-consult-studio"
}

variable "oss_docs_bucket" {
  description = "产品文档站桶名（OSS 全局唯一；可覆盖，默认 qtcloud-consult-docs）"
  type        = string
  default     = "qtcloud-consult-docs"
}

variable "oss_endpoint" {
  description = "provider 运行时 OSS 接入点（FC 环境变量 QTCLOUD_OSS_ENDPOINT）"
  type        = string
  default     = "oss-cn-hangzhou.aliyuncs.com"
}

variable "oss_access_key_id" {
  description = "provider 访问数据桶的 AccessKey ID（注入 FC 环境变量 QTCLOUD_OSS_ACCESS_KEY_ID；会明文落 tfstate，后续换角色注入）"
  type        = string
  sensitive   = true
}

variable "oss_access_key_secret" {
  description = "provider 访问数据桶的 AccessKey Secret（注入 FC 环境变量 QTCLOUD_OSS_ACCESS_KEY_SECRET；会明文落 tfstate，后续换角色注入）"
  type        = string
  sensitive   = true
}

variable "api_base_url" {
  description = "API 网关基址（FC 环境变量 QTCLOUD_CONSULT_API_BASE_URL）；身份云地址由它派生为 <base>/qtcloud-auth"
  type        = string
  default     = "https://api.quanttide.com"
}

variable "fc_memory" {
  description = "FC 函数内存（MB）"
  type        = number
  default     = 512
}

variable "fc_timeout" {
  description = "FC 函数超时（秒）"
  type        = number
  default     = 60
}
