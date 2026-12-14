module "backup_storage" {
  source = "../../modules/backup-storage"

  bucket_name = "${local.name_prefix}-backup-${var.expected_aws_account_id}-${var.aws_region}"

  tags = local.common_tags

  depends_on = [terraform_data.safety_gate]
}

resource "aws_iam_role_policy" "postgresql_backup" {
  name = "${local.name_prefix}-postgresql-backup"
  role = module.iam.role_names["postgresql"]

  policy = jsonencode({
    Version = "2012-10-17"

    Statement = [
      {
        Sid    = "BucketLocation"
        Effect = "Allow"
        Action = ["s3:GetBucketLocation"]

        Resource = module.backup_storage.bucket_arn
      },
      {
        Sid    = "ListBackupPrefix"
        Effect = "Allow"
        Action = ["s3:ListBucket"]

        Resource = module.backup_storage.bucket_arn

        Condition = {
          StringLike = {
            "s3:prefix" = [
              "postgresql",
              "postgresql/*"
            ]
          }
        }
      },
      {
        Sid    = "ManageBackupObjects"
        Effect = "Allow"

        Action = [
          "s3:GetObject",
          "s3:PutObject",
          "s3:DeleteObject",
          "s3:AbortMultipartUpload",
          "s3:ListMultipartUploadParts"
        ]

        Resource = "${module.backup_storage.bucket_arn}/postgresql/*"
      }
    ]
  })

  depends_on = [terraform_data.safety_gate]
}
