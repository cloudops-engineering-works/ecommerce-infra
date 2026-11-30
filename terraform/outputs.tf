output "ci_role_arns" {
  description = "IAM role each pipeline assumes through GitHub OIDC"
  value       = { for key, role in aws_iam_role.ci : key => role.arn }
}

output "ecr_repository_urls" {
  description = "ECR repository URLs the pipelines push to"
  value       = { for key, repo in aws_ecr_repository.app : key => repo.repository_url }
}
