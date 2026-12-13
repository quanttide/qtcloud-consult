# ============================================================
# provider 运行时数据桶：方案清单（私有）
#
# 桶是 solutions 数据的正本：lite 改内容 = 传对象，不发镜像版本。
# 命名对齐 gallery 的数据桶约定 <应用>-provider；与旧产品 qtconsult 的
# 桶 qtconsult-provider 是两个应用的桶，不共用。
# ============================================================

resource "alicloud_oss_bucket" "data" {
  bucket = var.oss_data_bucket

  tags = {
    project     = var.project
    environment = var.environment
  }
}

# 桶私有：读写在 FC 内完成，不对外直连
resource "alicloud_oss_bucket_acl" "data" {
  bucket = alicloud_oss_bucket.data.bucket
  acl    = "private"
}
