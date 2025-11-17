variable "name_prefix" {
  description = "Prefix for resource names"
  type        = string
}

variable "event_rules" {
  description = "List of EventBridge rules to create"
  type = list(object({
    name                = string
    description         = string
    event_pattern       = string
    schedule_expression = string
    state              = string
  }))
  default = []
}

variable "event_targets" {
  description = "List of EventBridge targets"
  type = list(object({
    rule_index   = number
    target_id    = string
    arn          = string
    input        = string
    input_path   = string
    role_arn     = string
    input_transformer = object({
      input_paths    = map(string)
      input_template = string
    })
    kinesis_parameters = object({
      partition_key_path = string
    })
    run_command_parameters = object({
      run_command_targets = list(object({
        key    = string
        values = list(string)
      }))
    })
    ecs_parameters = object({
      task_definition_arn = string
      launch_type         = string
      task_count          = number
      platform_version    = string
      network_configuration = object({
        subnets          = list(string)
        security_groups  = list(string)
        assign_public_ip = bool
      })
    })
    batch_parameters = object({
      job_definition = string
      job_name       = string
    })
    sqs_parameters = object({
      message_group_id = string
    })
  }))
  default = []
}

variable "tags" {
  description = "Tags to apply to resources"
  type        = map(string)
  default     = {}
}