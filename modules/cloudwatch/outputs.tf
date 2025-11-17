output "log_group_names" {
  description = "Names of the CloudWatch log groups"
  value       = aws_cloudwatch_log_group.main[*].name
}

output "log_group_arns" {
  description = "ARNs of the CloudWatch log groups"
  value       = aws_cloudwatch_log_group.main[*].arn
}

output "metric_alarm_names" {
  description = "Names of the CloudWatch metric alarms"
  value       = aws_cloudwatch_metric_alarm.main[*].alarm_name
}

output "metric_alarm_arns" {
  description = "ARNs of the CloudWatch metric alarms"
  value       = aws_cloudwatch_metric_alarm.main[*].arn
}

output "dashboard_url" {
  description = "URL of the CloudWatch dashboard"
  value       = var.create_dashboard ? "https://${data.aws_region.current.name}.console.aws.amazon.com/cloudwatch/home?region=${data.aws_region.current.name}#dashboards:name=${aws_cloudwatch_dashboard.main[0].dashboard_name}" : null
}

output "sns_topic_arn" {
  description = "ARN of the SNS topic for alarms"
  value       = var.create_sns_topic ? aws_sns_topic.alarms[0].arn : null
}

data "aws_region" "current" {}