# Pipeline Outputs

output "codecommit_repository_arn" {
  description = "ARN of the CodeCommit repository"
  value       = module.codecommit.repository_arn
}

output "codecommit_repository_name" {
  description = "Name of the CodeCommit repository"
  value       = module.codecommit.repository_name
}

output "codecommit_clone_url_http" {
  description = "HTTPS clone URL of the CodeCommit repository"
  value       = module.codecommit.clone_url_http
}

output "codecommit_clone_url_ssh" {
  description = "SSH clone URL of the CodeCommit repository"
  value       = module.codecommit.clone_url_ssh
}

output "codepipeline_name" {
  description = "Name of the CodePipeline"
  value       = aws_codepipeline.main.name
}

output "codepipeline_arn" {
  description = "ARN of the CodePipeline"
  value       = aws_codepipeline.main.arn
}

output "artifacts_bucket_name" {
  description = "Name of the S3 artifacts bucket"
  value       = aws_s3_bucket.artifacts.bucket
}

output "artifacts_bucket_arn" {
  description = "ARN of the S3 artifacts bucket"
  value       = aws_s3_bucket.artifacts.arn
}

output "kms_key_arn" {
  description = "ARN of the KMS key used for encryption"
  value       = aws_kms_key.pipeline.arn
}

output "kms_key_alias" {
  description = "Alias of the KMS key"
  value       = aws_kms_alias.pipeline.name
}

output "cross_account_role_arns" {
  description = "ARNs of the cross-account roles"
  value = {
    for env, account in local.target_accounts :
    env => "arn:aws:iam::${account.account_id}:role/${account.role_name}"
  }
}

output "codebuild_validate_project_name" {
  description = "Name of the validation CodeBuild project"
  value       = aws_codebuild_project.validate.name
}

output "codebuild_plan_project_names" {
  description = "Names of the plan CodeBuild projects"
  value = {
    for env, project in aws_codebuild_project.plan :
    env => project.name
  }
}

output "codebuild_apply_project_names" {
  description = "Names of the apply CodeBuild projects"
  value = {
    for env, project in aws_codebuild_project.apply :
    env => project.name
  }
}