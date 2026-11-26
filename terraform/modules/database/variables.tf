variable "name_prefix" {
  description = "Prefix applied to RDS database identifiers and tags"
  type        = string
}

variable "db_subnet_group_name" {
  description = "Name of the Tier 3 RDS DB Subnet Group"
  type        = string
}

variable "rds_security_group_id" {
  description = "Security Group ID allowing PostgreSQL strictly from Tier 2"
  type        = string
}

variable "db_instance_class" {
  description = "RDS instance class (db.t4g.micro is AWS Free Tier eligible)"
  type        = string
  default     = "db.t4g.micro"
}

variable "engine_version" {
  description = "PostgreSQL major engine version"
  type        = string
  default     = "16"
}

variable "allocated_storage" {
  description = "Initial gp3 storage allocation in GB"
  type        = number
  default     = 20
}

variable "max_allocated_storage" {
  description = "Upper limit in GB for RDS storage autoscaling"
  type        = number
  default     = 50
}

variable "db_name" {
  description = "Initial PostgreSQL database name created on launch"
  type        = string
  default     = "vendure"
}

variable "db_username" {
  description = "Master PostgreSQL username"
  type        = string
  default     = "vendure"
}

variable "db_password" {
  description = "Master PostgreSQL password (minimum 8 characters)"
  type        = string
  sensitive   = true
}

variable "backup_retention_period" {
  description = "Days to retain automated RDS backups (0 disables backups)"
  type        = number
  default     = 1
}

variable "skip_final_snapshot" {
  description = "Skip final snapshot on destroy (true for home lab; set false in production)"
  type        = bool
  default     = true
}

variable "deletion_protection" {
  description = "Prevent accidental deletion (false for home lab; set true in production)"
  type        = bool
  default     = false
}
