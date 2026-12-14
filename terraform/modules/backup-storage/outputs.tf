output "bucket_name" {
  value = aws_s3_bucket.this.id
}

output "bucket_arn" {
  value = aws_s3_bucket.this.arn
}

output "backup_prefix" {
  value = "postgresql/"
}

output "summary" {
  value = {
    force_destroy = aws_s3_bucket.this.force_destroy

    versioning = (
      aws_s3_bucket_versioning.this.versioning_configuration[0].status
    )

    public_access_blocked = (
      aws_s3_bucket_public_access_block.this.block_public_acls &&
      aws_s3_bucket_public_access_block.this.block_public_policy &&
      aws_s3_bucket_public_access_block.this.ignore_public_acls &&
      aws_s3_bucket_public_access_block.this.restrict_public_buckets
    )
  }
}
