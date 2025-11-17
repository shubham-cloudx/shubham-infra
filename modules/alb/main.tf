# Application Load Balancer Module

resource "aws_lb" "main" {
  name               = "${var.name_prefix}-alb"
  internal           = var.internal
  load_balancer_type = "application"
  security_groups    = var.security_group_ids
  subnets            = var.subnet_ids

  enable_deletion_protection       = var.enable_deletion_protection
  enable_cross_zone_load_balancing = var.enable_cross_zone_load_balancing
  enable_http2                     = var.enable_http2
  enable_waf_fail_open            = var.enable_waf_fail_open
  drop_invalid_header_fields      = var.drop_invalid_header_fields
  preserve_host_header            = var.preserve_host_header
  idle_timeout                    = var.idle_timeout

  dynamic "access_logs" {
    for_each = var.enable_access_logs ? [1] : []
    content {
      bucket  = var.access_logs_bucket
      prefix  = var.access_logs_prefix
      enabled = true
    }
  }

  tags = merge(var.tags, {
    Name = "${var.name_prefix}-alb"
    Type = "ApplicationLoadBalancer"
  })
}

# Default Target Group
resource "aws_lb_target_group" "default" {
  name     = "${var.name_prefix}-default-tg"
  port     = var.default_target_group_port
  protocol = var.default_target_group_protocol
  vpc_id   = var.vpc_id

  target_type                       = var.target_type
  deregistration_delay              = var.deregistration_delay
  slow_start                        = var.slow_start
  load_balancing_algorithm_type     = var.load_balancing_algorithm_type
  preserve_client_ip                = var.preserve_client_ip
  protocol_version                  = var.protocol_version

  dynamic "health_check" {
    for_each = [var.health_check]
    content {
      enabled             = lookup(health_check.value, "enabled", true)
      healthy_threshold   = lookup(health_check.value, "healthy_threshold", 3)
      interval            = lookup(health_check.value, "interval", 30)
      matcher             = lookup(health_check.value, "matcher", "200")
      path                = lookup(health_check.value, "path", "/")
      port                = lookup(health_check.value, "port", "traffic-port")
      protocol            = lookup(health_check.value, "protocol", "HTTP")
      timeout             = lookup(health_check.value, "timeout", 5)
      unhealthy_threshold = lookup(health_check.value, "unhealthy_threshold", 3)
    }
  }

  dynamic "stickiness" {
    for_each = var.stickiness_enabled ? [var.stickiness] : []
    content {
      enabled         = true
      type            = stickiness.value.type
      cookie_duration = stickiness.value.cookie_duration
      cookie_name     = lookup(stickiness.value, "cookie_name", null)
    }
  }

  tags = merge(var.tags, {
    Name = "${var.name_prefix}-default-tg"
    Type = "TargetGroup"
  })

  lifecycle {
    create_before_destroy = true
  }
}

# HTTP Listener (redirect to HTTPS)
resource "aws_lb_listener" "http" {
  count = var.create_http_listener ? 1 : 0

  load_balancer_arn = aws_lb.main.arn
  port              = "80"
  protocol          = "HTTP"

  default_action {
    type = "redirect"

    redirect {
      port        = "443"
      protocol    = "HTTPS"
      status_code = "HTTP_301"
    }
  }

  tags = merge(var.tags, {
    Name = "${var.name_prefix}-http-listener"
    Type = "Listener"
  })
}

# HTTPS Listener
resource "aws_lb_listener" "https" {
  count = var.create_https_listener ? 1 : 0

  load_balancer_arn = aws_lb.main.arn
  port              = "443"
  protocol          = "HTTPS"
  ssl_policy        = var.ssl_policy
  certificate_arn   = var.certificate_arn

  default_action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.default.arn
  }

  tags = merge(var.tags, {
    Name = "${var.name_prefix}-https-listener"
    Type = "Listener"
  })
}

# Additional Listener Certificates
resource "aws_lb_listener_certificate" "additional" {
  count = length(var.additional_certificate_arns)

  listener_arn    = aws_lb_listener.https[0].arn
  certificate_arn = var.additional_certificate_arns[count.index]
}

# Target Group Attachments
resource "aws_lb_target_group_attachment" "main" {
  count = length(var.target_ids)

  target_group_arn = aws_lb_target_group.default.arn
  target_id        = var.target_ids[count.index]
  port             = var.target_ports[count.index]
}