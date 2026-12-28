output "state_bucket" {
  description = "Bucket to use in the S3 backend block of every stack."
  value       = aws_s3_bucket.state.id
}
