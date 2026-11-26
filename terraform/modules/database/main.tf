resource "aws_db_instance" "this" {
  identifier = "${var.name_prefix}-postgres"

  engine                     = "postgres"
  engine_version             = var.engine_version
  auto_minor_version_upgrade = true
  instance_class             = var.db_instance_class

  allocated_storage     = var.allocated_storage
  max_allocated_storage = var.max_allocated_storage
  storage_type          = "gp3"
  storage_encrypted     = true

  db_name  = var.db_name
  username = var.db_username
  password = var.db_password

  db_subnet_group_name   = var.db_subnet_group_name
  vpc_security_group_ids = [var.rds_security_group_id]
  publicly_accessible    = false
  multi_az               = false

  backup_retention_period = var.backup_retention_period
  skip_final_snapshot     = var.skip_final_snapshot
  deletion_protection     = var.deletion_protection

  tags = {
    Name = "${var.name_prefix}-postgres"
    Tier = "private-data"
  }

  lifecycle {
    precondition {
      condition     = length(var.db_password) >= 8
      error_message = "db_password must be at least 8 characters when create_rds = true (supply via terraform.tfvars or TF_VAR_db_password)."
    }
  }
}
