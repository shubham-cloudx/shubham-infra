# CloudWatch Module

# CloudWatch Log Groups
resource "aws_cloudwatch_log_group" "main" {
  count = length(var.log_groups)

  name              = var.log_groups[count.index].name
  retention_in_days = var.log_groups[count.index].retention_in_days
  kms_key_id        = var.log_groups[count.index].kms_key_id

  tags = merge(var.tags, {
    Name = var.log_groups[count.index].name
    Type = "CloudWatchLogGroup"
  })
}

# CloudWatch Metric Alarms
resource "aws_cloudwatch_metric_alarm" "main" {
  count = length(var.metric_alarms)

  alarm_name          = var.metric_alarms[count.index].alarm_name
  comparison_operator = var.metric_alarms[count.index].comparison_operator
  evaluation_periods  = var.metric_alarms[count.index].evaluation_periods
  metric_name         = var.metric_alarms[count.index].metric_name
  namespace           = var.metric_alarms[count.index].namespace
  period              = var.metric_alarms[count.index].period
  statistic           = var.metric_alarms[count.index].statistic
  threshold           = var.metric_alarms[count.index].threshold
  alarm_description   = var.metric_alarms[count.index].alarm_description
  alarm_actions       = var.metric_alarms[count.index].alarm_actions
  ok_actions          = var.metric_alarms[count.index].ok_actions
  treat_missing_data  = var.metric_alarms[count.index].treat_missing_data
  datapoints_to_alarm = var.metric_alarms[count.index].datapoints_to_alarm
  unit                = var.metric_alarms[count.index].unit

  dynamic "dimensions" {
    for_each = var.metric_alarms[count.index].dimensions != null ? [var.metric_alarms[count.index].dimensions] : []
    content {
      for k, v in dimensions.value : k => v
    }
  }

  tags = merge(var.tags, {
    Name = var.metric_alarms[count.index].alarm_name
    Type = "CloudWatchAlarm"
  })
}

# CloudWatch Dashboard
resource "aws_cloudwatch_dashboard" "main" {
  count = var.create_dashboard ? 1 : 0

  dashboard_name = "${var.name_prefix}-dashboard"

  dashboard_body = jsonencode({
    widgets = var.dashboard_widgets
  })
}

# SNS Topic for Alarms
resource "aws_sns_topic" "alarms" {
  count = var.create_sns_topic ? 1 : 0

  name         = "${var.name_prefix}-alarms"
  display_name = "${var.name_prefix} Alarms"

  kms_master_key_id = var.sns_kms_key_id

  tags = merge(var.tags, {
    Name = "${var.name_prefix}-alarms"
    Type = "SNSTopic"
  })
}

# SNS Topic Policy
resource "aws_sns_topic_policy" "alarms" {
  count = var.create_sns_topic ? 1 : 0

  arn = aws_sns_topic.alarms[0].arn

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Principal = {
          Service = "cloudwatch.amazonaws.com"
        }
        Action = [
          "sns:Publish"
        ]
        Resource = aws_sns_topic.alarms[0].arn
        Condition = {
          StringEquals = {
            "aws:SourceAccount" = data.aws_caller_identity.current.account_id
          }
        }
      }
    ]
  })
}

# SNS Topic Subscriptions
resource "aws_sns_topic_subscription" "alarms" {
  count = var.create_sns_topic ? length(var.sns_subscriptions) : 0

  topic_arn = aws_sns_topic.alarms[0].arn
  protocol  = var.sns_subscriptions[count.index].protocol
  endpoint  = var.sns_subscriptions[count.index].endpoint

  filter_policy = var.sns_subscriptions[count.index].filter_policy
}

# CloudWatch Composite Alarms
resource "aws_cloudwatch_composite_alarm" "main" {
  count = length(var.composite_alarms)

  alarm_name        = var.composite_alarms[count.index].alarm_name
  alarm_description = var.composite_alarms[count.index].alarm_description
  alarm_rule        = var.composite_alarms[count.index].alarm_rule
  alarm_actions     = var.composite_alarms[count.index].alarm_actions
  ok_actions        = var.composite_alarms[count.index].ok_actions
  actions_enabled   = var.composite_alarms[count.index].actions_enabled

  tags = merge(var.tags, {
    Name = var.composite_alarms[count.index].alarm_name
    Type = "CloudWatchCompositeAlarm"
  })
}

# Data sources
data "aws_caller_identity" "current" {}