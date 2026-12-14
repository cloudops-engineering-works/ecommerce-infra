output "security_group_ids" {
  value = module.security_groups.security_group_ids
}

output "security_summary" {
  value = module.security_groups.security_summary
}

output "iam_role_names" {
  value = module.iam.role_names
}

output "iam_role_arns" {
  value = module.iam.role_arns
}

output "instance_profile_names" {
  value = module.iam.instance_profile_names
}

output "iam_summary" {
  value = module.iam.iam_summary
}
