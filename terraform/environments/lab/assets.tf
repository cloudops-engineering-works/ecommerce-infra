locals {
  asset_environments = toset([
    "staging",
    "production"
  ])
}

resource "aws_s3_bucket" "application_assets" {
  for_each = local.asset_environments

  bucket = "${local.name_prefix}-${each.key}-assets-${var.expected_aws_account_id}-${var.aws_region}"

  force_destroy = false

  tags = merge(local.common_tags, {
    Component   = "ApplicationAssets"
    Environment = each.key
  })

  depends_on = [terraform_data.safety_gate]
}

resource "aws_s3_bucket_public_access_block" "application_assets" {
  for_each = aws_s3_bucket.application_assets

  bucket = each.value.id

  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

resource "aws_s3_bucket_ownership_controls" "application_assets" {
  for_each = aws_s3_bucket.application_assets

  bucket = each.value.id

  rule {
    object_ownership = "BucketOwnerEnforced"
  }
}

resource "aws_s3_bucket_server_side_encryption_configuration" "application_assets" {
  for_each = aws_s3_bucket.application_assets

  bucket = each.value.id

  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm = "AES256"
    }
  }
}

resource "aws_s3_bucket_versioning" "application_assets" {
  for_each = aws_s3_bucket.application_assets

  bucket = each.value.id

  versioning_configuration {
    status = "Enabled"
  }
}

resource "aws_s3_bucket_lifecycle_configuration" "application_assets" {
  for_each = aws_s3_bucket.application_assets

  bucket = each.value.id

  rule {
    id     = "cleanup-old-versions"
    status = "Enabled"

    filter {}

    noncurrent_version_expiration {
      noncurrent_days = 7
    }

    abort_incomplete_multipart_upload {
      days_after_initiation = 1
    }
  }

  depends_on = [
    aws_s3_bucket_versioning.application_assets
  ]
}

resource "aws_s3_bucket_policy" "application_assets" {
  for_each = aws_s3_bucket.application_assets

  bucket = each.value.id

  policy = jsonencode({
    Version = "2012-10-17"

    Statement = [{
      Sid       = "DenyInsecureTransport"
      Effect    = "Deny"
      Principal = "*"
      Action    = "s3:*"

      Resource = [
        each.value.arn,
        "${each.value.arn}/*"
      ]

      Condition = {
        Bool = {
          "aws:SecureTransport" = "false"
        }
      }
    }]
  })
}

output "application_asset_buckets" {
  description = "Application asset buckets by environment"

  value = {
    for environment, bucket in aws_s3_bucket.application_assets :
    environment => bucket.id
  }
}
