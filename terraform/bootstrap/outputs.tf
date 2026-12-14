output "aws_region" {
  description = "Configured AWS region for the Terraform state bucket."
  value       = var.aws_region
}

output "state_bucket_name" {
  description = "Planned name of the Terraform remote state bucket."
  value       = local.state_bucket_name
}

output "state_key" {
  description = "S3 object key intended for the lab Terraform state."
  value       = local.state_key
}

output "common_tags" {
  description = "Common tags for the Terraform bootstrap resources."
  value       = local.common_tags
}

output "authenticated_account_matches" {
  description = "Whether the authenticated AWS account matches the expected account."

  value = (
    data.aws_caller_identity.current.account_id ==
    var.expected_aws_account_id
  )
}

output "effective_aws_region" {
  description = "Effective region of the configured AWS provider."
  value       = data.aws_region.current.region
}

output "authenticated_region_matches" {
  description = "Whether the effective provider region matches the approved region."

  value = (
    data.aws_region.current.region == var.aws_region &&
    data.aws_region.current.region == "eu-north-1"
  )
}

output "configured_aws_profile" {
  description = "AWS profile explicitly selected in the provider configuration."
  value       = var.aws_profile
}
