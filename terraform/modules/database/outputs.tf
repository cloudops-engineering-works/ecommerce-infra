output "db_identifier" {
  description = "RDS DB instance identifier"
  value       = aws_db_instance.this.identifier
}

output "db_address" {
  description = "Private DNS hostname of the RDS PostgreSQL instance (use for DB_HOST)"
  value       = aws_db_instance.this.address
}

output "db_port" {
  description = "PostgreSQL listening port"
  value       = aws_db_instance.this.port
}

output "db_endpoint" {
  description = "Full host:port connection endpoint for RDS PostgreSQL"
  value       = aws_db_instance.this.endpoint
}

output "db_name" {
  description = "Initial database name created in PostgreSQL"
  value       = aws_db_instance.this.db_name
}
