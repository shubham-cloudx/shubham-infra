resource "aws_codebuild_project" "main" {
  name          = var.project_name
  description   = var.description
  service_role  = var.service_role_arn

  artifacts {
    type = var.artifacts_type
    location = var.artifacts_location
    name = var.artifacts_name
    namespace_type = var.artifacts_namespace_type
    packaging = var.artifacts_packaging
    path = var.artifacts_path
  }

  environment {
    compute_type                = var.compute_type
    image                      = var.image
    type                       = var.environment_type
    image_pull_credentials_type = var.image_pull_credentials_type
    privileged_mode            = var.privileged_mode

    dynamic "environment_variable" {
      for_each = var.environment_variables
      content {
        name  = environment_variable.value.name
        value = environment_variable.value.value
        type  = environment_variable.value.type
      }
    }
  }

  source {
    type = var.source_type
    location = var.source_location
    git_clone_depth = var.git_clone_depth
    buildspec = var.buildspec_file != "" ? var.buildspec_file : null

    dynamic "git_submodules_config" {
      for_each = var.fetch_submodules ? [1] : []
      content {
        fetch_submodules = true
      }
    }
  }

  dynamic "cache" {
    for_each = var.cache_type != "NO_CACHE" ? [1] : []
    content {
      type  = var.cache_type
      location = var.cache_location
      modes = var.cache_modes
    }
  }

  dynamic "logs_config" {
    for_each = var.enable_cloudwatch_logs || var.enable_s3_logs ? [1] : []
    content {
      dynamic "cloudwatch_logs" {
        for_each = var.enable_cloudwatch_logs ? [1] : []
        content {
          status      = "ENABLED"
          group_name  = var.cloudwatch_log_group_name
          stream_name = var.cloudwatch_log_stream_name
        }
      }

      dynamic "s3_logs" {
        for_each = var.enable_s3_logs ? [1] : []
        content {
          status   = "ENABLED"
          location = var.s3_logs_location
          encryption_disabled = var.s3_logs_encryption_disabled
        }
      }
    }
  }

  dynamic "vpc_config" {
    for_each = var.vpc_id != "" ? [1] : []
    content {
      vpc_id = var.vpc_id
      subnets = var.subnet_ids
      security_group_ids = var.security_group_ids
    }
  }

  tags = merge(var.tags, {
    Name = var.project_name
    Type = "CodeBuildProject"
  })
}