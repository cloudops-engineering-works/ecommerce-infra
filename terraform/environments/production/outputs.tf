output "aws_region" {
  description = "Region for the demo and Session Manager."
  value       = local.aws_region
}

output "instance_id" {
  description = "EC2 instance ID to use with Session Manager."
  value       = aws_instance.demo.id
}

output "postgres_primary_private_ip" {
  description = "Private address of PostgreSQL on the shared demo node."
  value       = aws_instance.demo.private_ip
}

output "ansible_inventory_path" {
  description = "Ansible inventory generated for this checkout."
  value       = local_file.ansible_inventory.filename
}
