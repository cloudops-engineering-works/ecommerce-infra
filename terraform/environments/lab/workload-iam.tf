variable "workload_credential_issuer_arn" {
  description = "IAM principal authorized to assume application asset roles"
  type        = string

  validation {
    condition = can(regex(
      "^arn:aws:iam::[0-9]{12}:role/.+$",
      var.workload_credential_issuer_arn
    ))

    error_message = "Provide a valid IAM role ARN, not an STS session ARN."
  }
}

resource "aws_iam_role" "application_assets" {
  for_each = local.asset_environments

  name = "${local.name_prefix}-${each.key}-assets"

  max_session_duration = 3600

  assume_role_policy = jsonencode({
    Version = "2012-10-17"

    Statement = [{
      Effect = "Allow"

      Principal = {
        AWS = var.workload_credential_issuer_arn
      }

      Action = "sts:AssumeRole"
    }]
  })

  tags = merge(local.common_tags, {
    Component   = "ApplicationAssets"
    Environment = each.key
  })

  depends_on = [terraform_data.safety_gate]
}

resource "aws_iam_role_policy" "application_assets" {
  for_each = aws_iam_role.application_assets

  name = "application-assets"
  role = each.value.id

  policy = jsonencode({
    Version = "2012-10-17"

    Statement = [
      {
        Sid    = "BucketAccess"
        Effect = "Allow"

        Action = [
          "s3:ListBucket",
          "s3:GetBucketLocation"
        ]

        Resource = aws_s3_bucket.application_assets[each.key].arn
      },
      {
        Sid    = "ObjectAccess"
        Effect = "Allow"

        Action = [
          "s3:GetObject",
          "s3:PutObject",
          "s3:DeleteObject",
          "s3:AbortMultipartUpload",
          "s3:ListMultipartUploadParts"
        ]

        Resource = "${aws_s3_bucket.application_assets[each.key].arn}/*"
      }
    ]
  })
}

output "application_asset_role_arns" {
  description = "Scoped IAM roles for application asset access"

  value = {
    for environment, role in aws_iam_role.application_assets :
    environment => role.arn
  }
}
