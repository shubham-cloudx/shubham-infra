# KMS Module Outputs

output "key_id" {
  description = "The globally unique identifier for the key"
  value       = aws_kms_key.main.key_id
}

output "key_arn" {
  description = "The Amazon Resource Name (ARN) of the key"
  value       = aws_kms_key.main.arn
}

output "alias_name" {
  description = "The display name of the alias"
  value       = aws_kms_alias.main.name
}

output "alias_arn" {
  description = "The Amazon Resource Name (ARN) of the key alias"
  value       = aws_kms_alias.main.arn
}

output "s3_key_id" {
  description = "The globally unique identifier for the S3 key"
  value       = var.create_s3_key ? aws_kms_key.s3[0].key_id : null
}

output "s3_key_arn" {
  description = "The Amazon Resource Name (ARN) of the S3 key"
  value       = var.create_s3_key ? aws_kms_key.s3[0].arn : null
}

output "s3_alias_name" {
  description = "The display name of the S3 alias"
  value       = var.create_s3_key ? aws_kms_alias.s3[0].name : null
}

output "cloudwatch_key_id" {
  description = "The globally unique identifier for the CloudWatch key"
  value       = var.create_cloudwatch_key ? aws_kms_key.cloudwatch[0].key_id : null
}

output "cloudwatch_key_arn" {
  description = "The Amazon Resource Name (ARN) of the CloudWatch key"
  value       = var.create_cloudwatch_key ? aws_kms_key.cloudwatch[0].arn : null
}

output "cloudwatch_alias_name" {
  description = "The display name of the CloudWatch alias"
  value       = var.create_cloudwatch_key ? aws_kms_alias.cloudwatch[0].name : null
}