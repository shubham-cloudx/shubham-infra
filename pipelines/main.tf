# Multi-Account Infrastructure Pipeline

terraform {
  required_version = ">= 1.0"
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
    random = {
      source  = "hashicorp/random"
      version = "~> 3.1"
    }
  }
}

# Provider configuration for pipeline account
provider "aws" {
  region = var.aws_region

  default_tags {
    tags = {
      Environment = "cicd"
      Project     = "multi-account-infrastructure"
      ManagedBy   = "terraform"
      Purpose     = "cicd-pipeline"
    }
  }
}

# Get current AWS account and region
data "aws_caller_identity" "current" {}
data "aws_region" "current" {}

# Local variables
locals {
  pipeline_name = "multiaccount-infra-pipeline"
  account_id    = data.aws_caller_identity.current.account_id
  region        = data.aws_region.current.name

  common_tags = {
    Environment = "cicd"
    Project     = "multi-account-infrastructure"
    ManagedBy   = "terraform"
    Purpose     = "cicd-pipeline"
  }

  # Cross-account role configuration
  target_accounts = {
    dev = {
      account_id = var.dev_account_id
      role_name  = "CrossAccountDeploymentRole"
    }
    qa = {
      account_id = var.qa_account_id
      role_name  = "CrossAccountDeploymentRole"
    }
    staging = {
      account_id = var.staging_account_id
      role_name  = "CrossAccountDeploymentRole"
    }
    prod = {
      account_id = var.prod_account_id
      role_name  = "CrossAccountDeploymentRole"
    }
  }
}

# Random suffix for unique resource naming
resource "random_id" "suffix" {
  byte_length = 4
}

# S3 Bucket for Pipeline Artifacts
resource "aws_s3_bucket" "artifacts" {
  bucket = "${local.pipeline_name}-artifacts-${random_id.suffix.hex}"

  tags = merge(local.common_tags, {
    Name = "${local.pipeline_name}-artifacts"
    Type = "S3Bucket"
  })
}

resource "aws_s3_bucket_versioning" "artifacts" {
  bucket = aws_s3_bucket.artifacts.id
  versioning_configuration {
    status = "Enabled"
  }
}

resource "aws_s3_bucket_server_side_encryption_configuration" "artifacts" {
  bucket = aws_s3_bucket.artifacts.id

  rule {
    apply_server_side_encryption_by_default {
      kms_master_key_id = aws_kms_key.pipeline.arn
      sse_algorithm     = "aws:kms"
    }
    bucket_key_enabled = true
  }
}

resource "aws_s3_bucket_public_access_block" "artifacts" {
  bucket = aws_s3_bucket.artifacts.id

  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

resource "aws_s3_bucket_lifecycle_configuration" "artifacts" {
  bucket = aws_s3_bucket.artifacts.id

  rule {
    id     = "artifacts_lifecycle"
    status = "Enabled"

    expiration {
      days = 30
    }

    noncurrent_version_expiration {
      noncurrent_days = 7
    }
  }
}

# KMS Key for Pipeline
resource "aws_kms_key" "pipeline" {
  description             = "KMS key for multi-account infrastructure pipeline"
  deletion_window_in_days = 7
  enable_key_rotation     = true

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid    = "Enable IAM User Permissions"
        Effect = "Allow"
        Principal = {
          AWS = "arn:aws:iam::${local.account_id}:root"
        }
        Action   = "kms:*"
        Resource = "*"
      },
      {
        Sid    = "Allow use of the key for CodePipeline"
        Effect = "Allow"
        Principal = {
          Service = [
            "codepipeline.amazonaws.com",
            "codebuild.amazonaws.com",
            "s3.amazonaws.com"
          ]
        }
        Action = [
          "kms:Decrypt",
          "kms:GenerateDataKey",
          "kms:GenerateDataKeyWithoutPlaintext",
          "kms:ReEncrypt*",
          "kms:CreateGrant",
          "kms:DescribeKey"
        ]
        Resource = "*"
      }
    ]
  })

  tags = merge(local.common_tags, {
    Name = "${local.pipeline_name}-kms-key"
    Type = "KMSKey"
  })
}

resource "aws_kms_alias" "pipeline" {
  name          = "alias/${local.pipeline_name}-key"
  target_key_id = aws_kms_key.pipeline.key_id
}

# CodeCommit Repository
module "codecommit" {
  source = "../modules/codecommit"

  repository_name = "${local.pipeline_name}-repo"
  description     = "Repository for multi-account infrastructure code"

  tags = local.common_tags
}

# IAM Module for Cross-Account Roles
module "iam" {
  source = "../modules/iam"

  name_prefix         = local.pipeline_name
  target_account_ids  = [for env, config in local.target_accounts : config.account_id]
  target_account_names = [for env, config in local.target_accounts : env]
  trusted_account_arns = ["arn:aws:iam::${local.account_id}:root"]
  external_id         = var.cross_account_external_id

  artifacts_bucket_arn       = aws_s3_bucket.artifacts.arn
  codecommit_repository_arn  = module.codecommit.repository_arn
  create_eventbridge_role    = true

  tags = local.common_tags
}

# CodeBuild Projects
resource "aws_codebuild_project" "validate" {
  name         = "${local.pipeline_name}-validate"
  description  = "Terraform validation and linting"
  service_role = module.iam.codebuild_role_arn

  artifacts {
    type = "CODEPIPELINE"
  }

  environment {
    compute_type = "BUILD_GENERAL1_SMALL"
    image        = "aws/codebuild/standard:5.0"
    type         = "LINUX_CONTAINER"

    environment_variable {
      name  = "AWS_DEFAULT_REGION"
      value = local.region
    }
  }

  source {
    type      = "CODEPIPELINE"
    buildspec = "buildspec-validate.yml"
  }

  tags = merge(local.common_tags, {
    Name = "${local.pipeline_name}-validate"
    Type = "CodeBuildProject"
    Stage = "Validation"
  })
}

resource "aws_codebuild_project" "plan" {
  for_each = local.target_accounts

  name         = "${local.pipeline_name}-plan-${each.key}"
  description  = "Terraform plan for ${each.key} environment"
  service_role = module.iam.codebuild_role_arn

  artifacts {
    type = "CODEPIPELINE"
  }

  environment {
    compute_type = "BUILD_GENERAL1_SMALL"
    image        = "aws/codebuild/standard:5.0"
    type         = "LINUX_CONTAINER"

    environment_variable {
      name  = "AWS_DEFAULT_REGION"
      value = local.region
    }
    environment_variable {
      name  = "ENVIRONMENT"
      value = each.key
    }
    environment_variable {
      name  = "CROSS_ACCOUNT_ROLE_ARN"
      value = "arn:aws:iam::${each.value.account_id}:role/${each.value.role_name}"
    }
  }

  source {
    type      = "CODEPIPELINE"
    buildspec = "buildspec-plan.yml"
  }

  tags = merge(local.common_tags, {
    Name = "${local.pipeline_name}-plan-${each.key}"
    Type = "CodeBuildProject"
    Stage = "Plan"
    Environment = each.key
  })
}

resource "aws_codebuild_project" "apply" {
  for_each = local.target_accounts

  name         = "${local.pipeline_name}-apply-${each.key}"
  description  = "Terraform apply for ${each.key} environment"
  service_role = module.iam.codebuild_role_arn

  artifacts {
    type = "CODEPIPELINE"
  }

  environment {
    compute_type = "BUILD_GENERAL1_SMALL"
    image        = "aws/codebuild/standard:5.0"
    type         = "LINUX_CONTAINER"

    environment_variable {
      name  = "AWS_DEFAULT_REGION"
      value = local.region
    }
    environment_variable {
      name  = "ENVIRONMENT"
      value = each.key
    }
    environment_variable {
      name  = "CROSS_ACCOUNT_ROLE_ARN"
      value = "arn:aws:iam::${each.value.account_id}:role/${each.value.role_name}"
    }
  }

  source {
    type      = "CODEPIPELINE"
    buildspec = "buildspec-apply.yml"
  }

  tags = merge(local.common_tags, {
    Name = "${local.pipeline_name}-apply-${each.key}"
    Type = "CodeBuildProject"
    Stage = "Apply"
    Environment = each.key
  })
}

# CodePipeline
resource "aws_codepipeline" "main" {
  name     = local.pipeline_name
  role_arn = module.iam.codepipeline_role_arn

  artifact_store {
    location = aws_s3_bucket.artifacts.bucket
    type     = "S3"

    encryption_key {
      id   = aws_kms_key.pipeline.arn
      type = "KMS"
    }
  }

  stage {
    name = "Source"

    action {
      name             = "Source"
      category         = "Source"
      owner            = "AWS"
      provider         = "CodeCommit"
      version          = "1"
      output_artifacts = ["source_output"]

      configuration = {
        RepositoryName = module.codecommit.repository_name
        BranchName     = var.source_branch_name
      }
    }
  }

  stage {
    name = "Validate"

    action {
      name             = "Validate"
      category         = "Build"
      owner            = "AWS"
      provider         = "CodeBuild"
      version          = "1"
      input_artifacts  = ["source_output"]
      output_artifacts = ["validate_output"]

      configuration = {
        ProjectName = aws_codebuild_project.validate.name
      }
    }
  }

  # DEV Environment
  stage {
    name = "Plan-Dev"

    action {
      name             = "Plan-Dev"
      category         = "Build"
      owner            = "AWS"
      provider         = "CodeBuild"
      version          = "1"
      input_artifacts  = ["validate_output"]
      output_artifacts = ["plan_dev_output"]

      configuration = {
        ProjectName = aws_codebuild_project.plan["dev"].name
      }
    }
  }

  stage {
    name = "Deploy-Dev"

    action {
      name            = "Deploy-Dev"
      category        = "Build"
      owner           = "AWS"
      provider        = "CodeBuild"
      version         = "1"
      input_artifacts = ["plan_dev_output"]

      configuration = {
        ProjectName = aws_codebuild_project.apply["dev"].name
      }
    }
  }

  # QA Environment
  stage {
    name = "Plan-QA"

    action {
      name             = "Plan-QA"
      category         = "Build"
      owner            = "AWS"
      provider         = "CodeBuild"
      version          = "1"
      input_artifacts  = ["validate_output"]
      output_artifacts = ["plan_qa_output"]

      configuration = {
        ProjectName = aws_codebuild_project.plan["qa"].name
      }
    }
  }

  stage {
    name = "Approve-QA"

    action {
      name     = "Approve-QA"
      category = "Approval"
      owner    = "AWS"
      provider = "Manual"
      version  = "1"

      configuration = {
        NotificationArn = var.approval_sns_topic_arn
        CustomData      = "Please review and approve deployment to QA environment"
      }
    }
  }

  stage {
    name = "Deploy-QA"

    action {
      name            = "Deploy-QA"
      category        = "Build"
      owner           = "AWS"
      provider        = "CodeBuild"
      version         = "1"
      input_artifacts = ["plan_qa_output"]

      configuration = {
        ProjectName = aws_codebuild_project.apply["qa"].name
      }
    }
  }

  # Staging Environment
  stage {
    name = "Plan-Staging"

    action {
      name             = "Plan-Staging"
      category         = "Build"
      owner            = "AWS"
      provider         = "CodeBuild"
      version          = "1"
      input_artifacts  = ["validate_output"]
      output_artifacts = ["plan_staging_output"]

      configuration = {
        ProjectName = aws_codebuild_project.plan["staging"].name
      }
    }
  }

  stage {
    name = "Approve-Staging"

    action {
      name     = "Approve-Staging"
      category = "Approval"
      owner    = "AWS"
      provider = "Manual"
      version  = "1"

      configuration = {
        NotificationArn = var.approval_sns_topic_arn
        CustomData      = "Please review and approve deployment to Staging environment"
      }
    }
  }

  stage {
    name = "Deploy-Staging"

    action {
      name            = "Deploy-Staging"
      category        = "Build"
      owner           = "AWS"
      provider        = "CodeBuild"
      version         = "1"
      input_artifacts = ["plan_staging_output"]

      configuration = {
        ProjectName = aws_codebuild_project.apply["staging"].name
      }
    }
  }

  # Production Environment
  stage {
    name = "Plan-Production"

    action {
      name             = "Plan-Production"
      category         = "Build"
      owner            = "AWS"
      provider         = "CodeBuild"
      version          = "1"
      input_artifacts  = ["validate_output"]
      output_artifacts = ["plan_prod_output"]

      configuration = {
        ProjectName = aws_codebuild_project.plan["prod"].name
      }
    }
  }

  stage {
    name = "Approve-Production"

    action {
      name     = "Approve-Production"
      category = "Approval"
      owner    = "AWS"
      provider = "Manual"
      version  = "1"

      configuration = {
        NotificationArn = var.approval_sns_topic_arn
        CustomData      = "CRITICAL: Please review and approve deployment to PRODUCTION environment"
      }
    }
  }

  stage {
    name = "Deploy-Production"

    action {
      name            = "Deploy-Production"
      category        = "Build"
      owner           = "AWS"
      provider        = "CodeBuild"
      version         = "1"
      input_artifacts = ["plan_prod_output"]

      configuration = {
        ProjectName = aws_codebuild_project.apply["prod"].name
      }
    }
  }

  tags = local.common_tags
}

# EventBridge Rule for automatic pipeline execution
resource "aws_cloudwatch_event_rule" "codecommit_change" {
  name        = "${local.pipeline_name}-trigger"
  description = "Trigger pipeline on CodeCommit changes"

  event_pattern = jsonencode({
    source      = ["aws.codecommit"]
    detail-type = ["CodeCommit Repository State Change"]
    resources   = [module.codecommit.repository_arn]
    detail = {
      event = ["referenceUpdated"]
      referenceType = ["branch"]
      referenceName = [var.source_branch_name]
    }
  })

  tags = local.common_tags
}

resource "aws_cloudwatch_event_target" "codepipeline" {
  rule      = aws_cloudwatch_event_rule.codecommit_change.name
  target_id = "CodePipelineTarget"
  arn       = aws_codepipeline.main.arn
  role_arn  = module.iam.eventbridge_role_arn
}