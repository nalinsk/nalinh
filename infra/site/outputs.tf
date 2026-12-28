output "site_bucket" {
  description = "Bucket the deploy workflow uploads to."
  value       = aws_s3_bucket.site.id
}

output "distribution_id" {
  description = "Distribution the deploy workflow invalidates."
  value       = aws_cloudfront_distribution.site.id
}

output "distribution_domain_name" {
  description = "CloudFront domain name, useful for testing before DNS resolves."
  value       = aws_cloudfront_distribution.site.domain_name
}

output "site_url" {
  value = "https://${var.domain_name}/"
}
