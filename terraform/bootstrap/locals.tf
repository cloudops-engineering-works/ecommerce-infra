locals {
  name_prefix = "${var.project_name}-${var.environment}"

  state_bucket_name = "${local.name_prefix}-tfstate-${var.expected_aws_account_id}-${var.aws_region}"

  state_key = "${var.environment}/terraform.tfstate"

  common_tags = merge(
    var.additional_tags,
    {
      Project     = var.project_name
      Environment = var.environment
      ManagedBy   = "Terraform"
      Purpose     = "HomeLab"
      Component   = "TerraformState"
    }
  )
}
