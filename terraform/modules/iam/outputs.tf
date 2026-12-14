output "role_names" {
  value = {
    for key, role in aws_iam_role.node :
    key => role.name
  }
}

output "role_arns" {
  value = {
    for key, role in aws_iam_role.node :
    key => role.arn
  }
}

output "instance_profile_names" {
  value = {
    for key, profile in aws_iam_instance_profile.node :
    key => profile.name
  }
}

output "iam_summary" {
  value = {
    roles             = length(aws_iam_role.node)
    instance_profiles = length(aws_iam_instance_profile.node)
    ssm_attachments   = length(aws_iam_role_policy_attachment.ssm)
  }
}
