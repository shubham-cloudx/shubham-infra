resource "aws_codepipeline" "main" {
  name     = var.pipeline_name
  role_arn = var.service_role_arn

  artifact_store {
    location = var.artifacts_bucket_name
    type     = "S3"

    dynamic "encryption_key" {
      for_each = var.kms_key_arn != "" ? [1] : []
      content {
        id   = var.kms_key_arn
        type = "KMS"
      }
    }
  }

  dynamic "stage" {
    for_each = var.stages
    content {
      name = stage.value.name

      dynamic "action" {
        for_each = stage.value.actions
        content {
          name             = action.value.name
          category         = action.value.category
          owner            = action.value.owner
          provider         = action.value.provider
          version          = action.value.version
          input_artifacts  = action.value.input_artifacts
          output_artifacts = action.value.output_artifacts
          configuration    = action.value.configuration
          role_arn        = action.value.role_arn
          run_order       = action.value.run_order
          region          = action.value.region
        }
      }
    }
  }

  tags = merge(var.tags, {
    Name = var.pipeline_name
    Type = "CodePipeline"
  })
}

# EventBridge Rule for automatic pipeline execution
resource "aws_cloudwatch_event_rule" "codecommit_change" {
  count = var.create_trigger_rule ? 1 : 0

  name        = "${var.pipeline_name}-codecommit-trigger"
  description = "Trigger pipeline on CodeCommit changes"

  event_pattern = jsonencode({
    source      = ["aws.codecommit"]
    detail-type = ["CodeCommit Repository State Change"]
    resources   = [var.codecommit_repository_arn]
    detail = {
      event = ["referenceUpdated"]
      referenceType = ["branch"]
      referenceName = [var.trigger_branch]
    }
  })

  tags = merge(var.tags, {
    Name = "${var.pipeline_name}-codecommit-trigger"
    Type = "EventBridgeRule"
  })
}

resource "aws_cloudwatch_event_target" "codepipeline" {
  count = var.create_trigger_rule ? 1 : 0

  rule      = aws_cloudwatch_event_rule.codecommit_change[0].name
  target_id = "CodePipelineTarget"
  arn       = aws_codepipeline.main.arn
  role_arn  = var.eventbridge_role_arn
}