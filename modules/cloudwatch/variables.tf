variable "name_prefix" {
  description = "Prefix for resource names"
  type        = string
}

variable "log_groups" {
  description = "List of log groups to create"
  type = list(object({
    name              = string
    retention_in_days = number
    kms_key_id        = string
  }))
  default = []
}

variable "metric_alarms" {
  description = "List of metric alarms to create"
  type = list(object({
    alarm_name          = string
    comparison_operator = string
    evaluation_periods  = number
    metric_name         = string
    namespace           = string
    period              = number
    statistic           = string
    threshold           = number
    alarm_description   = string
    alarm_actions       = list(string)
    ok_actions          = list(string)
    treat_missing_data  = string
    datapoints_to_alarm = number
    unit                = string
    dimensions          = map(string)
  }))
  default = []
}

variable "create_dashboard" {
  description = "Create CloudWatch dashboard"
  type        = bool
  default     = false
}

variable "dashboard_widgets" {
  description = "Dashboard widgets configuration"
  type        = any
  default     = []
}

variable "create_sns_topic" {
  description = "Create SNS topic for alarms"
  type        = bool
  default     = false
}

variable "sns_kms_key_id" {
  description = "KMS key ID for SNS topic encryption"
  type        = string
  default     = ""
}

variable "sns_subscriptions" {
  description = "SNS topic subscriptions"
  type = list(object({
    protocol      = string
    endpoint      = string
    filter_policy = string
  }))
  default = []
}

variable "composite_alarms" {
  description = "List of composite alarms to create"
  type = list(object({
    alarm_name        = string
    alarm_description = string
    alarm_rule        = string
    alarm_actions     = list(string)
    ok_actions        = list(string)
    actions_enabled   = bool
  }))
  default = []
}

variable "tags" {
  description = "Tags to apply to resources"
  type        = map(string)
  default     = {}
}