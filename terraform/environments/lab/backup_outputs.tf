output "postgresql_backup_bucket" {
  value = module.backup_storage.bucket_name
}

output "postgresql_backup_prefix" {
  value = module.backup_storage.backup_prefix
}

output "backup_summary" {
  value = module.backup_storage.summary
}
