# CloudTrail Module Outputs

output "cloudtrail_id" {
  description = "The name of the CloudTrail"
  value       = aws_cloudtrail.main.id
}

output "cloudtrail_arn" {
  description = "The Amazon Resource Name of the CloudTrail"
  value       = aws_cloudtrail.main.arn
}

output "cloudtrail_home_region" {
  description = "The region in which the trail was created"
  value       = aws_cloudtrail.main.home_region
}

output "s3_bucket_id" {
  description = "The name of the S3 bucket"
  value       = var.create_s3_bucket ? aws_s3_bucket.cloudtrail[0].id : null
}

output "s3_bucket_arn" {
  description = "The ARN of the S3 bucket"
  value       = var.create_s3_bucket ? aws_s3_bucket.cloudtrail[0].arn : null
}

output "s3_bucket_domain_name" {
  description = "The bucket domain name"
  value       = var.create_s3_bucket ? aws_s3_bucket.cloudtrail[0].bucket_domain_name : null
}

output "cloudwatch_log_group_name" {
  description = "The name of the CloudWatch log group"
  value       = var.enable_cloudwatch_logs ? aws_cloudwatch_log_group.cloudtrail[0].name : null
}

output "cloudwatch_log_group_arn" {
  description = "The ARN of the CloudWatch log group"
  value       = var.enable_cloudwatch_logs ? aws_cloudwatch_log_group.cloudtrail[0].arn : null
}

output "cloudtrail_cloudwatch_role_arn" {
  description = "The ARN of the CloudTrail CloudWatch role"
  value       = var.enable_cloudwatch_logs ? aws_iam_role.cloudtrail_cloudwatch_role[0].arn : null
}