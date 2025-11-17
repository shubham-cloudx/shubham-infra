# IAM Module Outputs

output "cross_account_role_arns" {
  description = "ARNs of the cross-account roles"
  value       = aws_iam_role.cross_account_role[*].arn
}

output "cross_account_role_names" {
  description = "Names of the cross-account roles"
  value       = aws_iam_role.cross_account_role[*].name
}

output "cross_account_policy_arns" {
  description = "ARNs of the cross-account deployment policies"
  value       = aws_iam_policy.cross_account_deployment[*].arn
}

output "codepipeline_role_arn" {
  description = "ARN of the CodePipeline service role"
  value       = aws_iam_role.codepipeline_role.arn
}

output "codepipeline_role_name" {
  description = "Name of the CodePipeline service role"
  value       = aws_iam_role.codepipeline_role.name
}

output "codebuild_role_arn" {
  description = "ARN of the CodeBuild service role"
  value       = aws_iam_role.codebuild_role.arn
}

output "codebuild_role_name" {
  description = "Name of the CodeBuild service role"
  value       = aws_iam_role.codebuild_role.name
}

output "eventbridge_role_arn" {
  description = "ARN of the EventBridge service role"
  value       = var.create_eventbridge_role ? aws_iam_role.eventbridge_role[0].arn : null
}

output "eventbridge_role_name" {
  description = "Name of the EventBridge service role"
  value       = var.create_eventbridge_role ? aws_iam_role.eventbridge_role[0].name : null
}