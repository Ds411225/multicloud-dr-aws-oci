output "bucket_name" {
  description = "Bucket de backup."
  value       = aws_s3_bucket.backup.id
}

output "bucket_arn" {
  description = "ARN do bucket de backup."
  value       = aws_s3_bucket.backup.arn
}
