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
