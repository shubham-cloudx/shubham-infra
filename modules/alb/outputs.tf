# ALB Module Outputs

output "load_balancer_id" {
  description = "The ID and ARN of the load balancer"
  value       = aws_lb.main.id
}

output "load_balancer_arn" {
  description = "The ARN of the load balancer"
  value       = aws_lb.main.arn
}

output "load_balancer_arn_suffix" {
  description = "The ARN suffix for use with CloudWatch Metrics"
  value       = aws_lb.main.arn_suffix
}

output "load_balancer_dns_name" {
  description = "The DNS name of the load balancer"
  value       = aws_lb.main.dns_name
}

output "load_balancer_canonical_hosted_zone_id" {
  description = "The canonical hosted zone ID of the load balancer"
  value       = aws_lb.main.zone_id
}

output "target_group_id" {
  description = "The ID of the default target group"
  value       = aws_lb_target_group.default.id
}

output "target_group_arn" {
  description = "The ARN of the default target group"
  value       = aws_lb_target_group.default.arn
}

output "target_group_arn_suffix" {
  description = "The ARN suffix for use with CloudWatch Metrics"
  value       = aws_lb_target_group.default.arn_suffix
}

output "target_group_name" {
  description = "The name of the default target group"
  value       = aws_lb_target_group.default.name
}

output "http_listener_arn" {
  description = "The ARN of the HTTP listener"
  value       = var.create_http_listener ? aws_lb_listener.http[0].arn : null
}

output "https_listener_arn" {
  description = "The ARN of the HTTPS listener"
  value       = var.create_https_listener ? aws_lb_listener.https[0].arn : null
}

output "load_balancer_hosted_zone_id" {
  description = "The hosted zone ID of the load balancer"
  value       = aws_lb.main.zone_id
}