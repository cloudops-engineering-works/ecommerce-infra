output "instance_ids" {
  description = "EC2 instance IDs of the PostgreSQL servers, keyed by role (primary, replica)"
  value       = { for role, server in aws_instance.postgres : role => server.id }
}

output "private_ips" {
  description = "Private IP addresses of the PostgreSQL servers, keyed by role (primary, replica)"
  value       = { for role, server in aws_instance.postgres : role => server.private_ip }
}

output "availability_zones" {
  description = "Availability Zones of the PostgreSQL servers, keyed by role (primary, replica)"
  value       = { for role, server in aws_instance.postgres : role => server.availability_zone }
}

output "primary_private_ip" {
  description = "Private IP of the PostgreSQL primary, which the backend connects to (DB_HOST)"
  value       = aws_instance.postgres["primary"].private_ip
}
