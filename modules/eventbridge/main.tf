# EventBridge Module

resource "aws_cloudwatch_event_rule" "main" {
  count = length(var.event_rules)

  name        = var.event_rules[count.index].name
  description = var.event_rules[count.index].description

  event_pattern   = var.event_rules[count.index].event_pattern
  schedule_expression = var.event_rules[count.index].schedule_expression

  state = var.event_rules[count.index].state

  tags = merge(var.tags, {
    Name = var.event_rules[count.index].name
    Type = "EventBridgeRule"
  })
}

resource "aws_cloudwatch_event_target" "main" {
  count = length(var.event_targets)

  rule      = aws_cloudwatch_event_rule.main[var.event_targets[count.index].rule_index].name
  target_id = var.event_targets[count.index].target_id
  arn       = var.event_targets[count.index].arn

  input                = var.event_targets[count.index].input
  input_path          = var.event_targets[count.index].input_path
  role_arn            = var.event_targets[count.index].role_arn

  dynamic "input_transformer" {
    for_each = var.event_targets[count.index].input_transformer != null ? [var.event_targets[count.index].input_transformer] : []
    content {
      input_paths    = input_transformer.value.input_paths
      input_template = input_transformer.value.input_template
    }
  }

  dynamic "kinesis_parameters" {
    for_each = var.event_targets[count.index].kinesis_parameters != null ? [var.event_targets[count.index].kinesis_parameters] : []
    content {
      partition_key_path = kinesis_parameters.value.partition_key_path
    }
  }

  dynamic "run_command_parameters" {
    for_each = var.event_targets[count.index].run_command_parameters != null ? [var.event_targets[count.index].run_command_parameters] : []
    content {
      dynamic "run_command_target" {
        for_each = run_command_parameters.value.run_command_targets
        content {
          key    = run_command_target.value.key
          values = run_command_target.value.values
        }
      }
    }
  }

  dynamic "ecs_parameters" {
    for_each = var.event_targets[count.index].ecs_parameters != null ? [var.event_targets[count.index].ecs_parameters] : []
    content {
      task_definition_arn = ecs_parameters.value.task_definition_arn
      launch_type         = ecs_parameters.value.launch_type
      task_count          = ecs_parameters.value.task_count
      platform_version    = ecs_parameters.value.platform_version

      dynamic "network_configuration" {
        for_each = ecs_parameters.value.network_configuration != null ? [ecs_parameters.value.network_configuration] : []
        content {
          subnets          = network_configuration.value.subnets
          security_groups  = network_configuration.value.security_groups
          assign_public_ip = network_configuration.value.assign_public_ip
        }
      }
    }
  }

  dynamic "batch_parameters" {
    for_each = var.event_targets[count.index].batch_parameters != null ? [var.event_targets[count.index].batch_parameters] : []
    content {
      job_definition = batch_parameters.value.job_definition
      job_name       = batch_parameters.value.job_name
    }
  }

  dynamic "sqs_parameters" {
    for_each = var.event_targets[count.index].sqs_parameters != null ? [var.event_targets[count.index].sqs_parameters] : []
    content {
      message_group_id = sqs_parameters.value.message_group_id
    }
  }
}