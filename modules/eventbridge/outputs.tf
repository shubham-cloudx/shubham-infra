output "event_rule_names" {
  description = "Names of the EventBridge rules"
  value       = aws_cloudwatch_event_rule.main[*].name
}

output "event_rule_arns" {
  description = "ARNs of the EventBridge rules"
  value       = aws_cloudwatch_event_rule.main[*].arn
}