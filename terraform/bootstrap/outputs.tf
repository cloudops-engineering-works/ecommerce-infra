output "state_bucket_name" {
  description = "Name of the S3 bucket holding the Terraform state"
  value       = aws_s3_bucket.state.bucket
}

output "backend_config" {
  description = "Contents for environments/production/backend.hcl"
  value       = <<-EOT
    bucket       = "${aws_s3_bucket.state.bucket}"
    key          = "production/terraform.tfstate"
    region       = "${var.aws_region}"
    use_lockfile = true
    encrypt      = true
  EOT
}
