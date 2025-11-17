# CloudTrail Module Variables

variable "name_prefix" {
  description = "Prefix for resource names"
  type        = string
}

variable "s3_bucket_name" {
  description = "Name of the S3 bucket for CloudTrail logs"
  type        = string
}

variable "s3_key_prefix" {
  description = "S3 key prefix for CloudTrail logs"
  type        = string
  default     = ""
}

variable "include_global_service_events" {
  description = "Whether to include global service events"
  type        = bool
  default     = true
}

variable "is_multi_region_trail" {
  description = "Whether the trail is created in all regions"
  type        = bool
  default     = true
}

variable "is_organization_trail" {
  description = "Whether the trail is an AWS Organizations trail"
  type        = bool
  default     = false
}

variable "enable_logging" {
  description = "Enable logging for the trail"
  type        = bool
  default     = true
}

variable "enable_log_file_validation" {
  description = "Whether to validate log file integrity"
  type        = bool
  default     = true
}

variable "kms_key_id" {
  description = "KMS key ID for encrypting CloudTrail logs"
  type        = string
  default     = ""
}

variable "create_s3_bucket" {
  description = "Whether to create the S3 bucket for CloudTrail logs"
  type        = bool
  default     = true
}

variable "s3_force_destroy" {
  description = "Force destroy the S3 bucket even if not empty"
  type        = bool
  default     = false
}

variable "enable_lifecycle" {
  description = "Enable lifecycle configuration for S3 bucket"
  type        = bool
  default     = true
}

variable "lifecycle_expiration_days" {
  description = "Number of days after which objects expire"
  type        = number
  default     = 90
}

variable "enable_noncurrent_version_expiration" {
  description = "Enable expiration of noncurrent object versions"
  type        = bool
  default     = true
}

variable "noncurrent_version_expiration_days" {
  description = "Number of days after which noncurrent object versions expire"
  type        = number
  default     = 30
}

variable "lifecycle_transitions" {
  description = "List of lifecycle transition rules"
  type = list(object({
    days          = number
    storage_class = string
  }))
  default = [
    {
      days          = 30
      storage_class = "STANDARD_IA"
    },
    {
      days          = 60
      storage_class = "GLACIER"
    }
  ]
}

variable "enable_cloudwatch_logs" {
  description = "Enable CloudWatch Logs for CloudTrail"
  type        = bool
  default     = false
}

variable "cloudwatch_logs_retention_days" {
  description = "CloudWatch Logs retention period"
  type        = number
  default     = 14
}

variable "cloudwatch_kms_key_id" {
  description = "KMS key ID for encrypting CloudWatch logs"
  type        = string
  default     = ""
}

variable "event_selectors" {
  description = "List of event selectors"
  type = list(object({
    read_write_type                 = optional(string)
    include_management_events       = optional(bool)
    exclude_management_event_sources = optional(list(string))
    data_resources = optional(list(object({
      type   = string
      values = list(string)
    })))
  }))
  default = []
}

variable "insight_selectors" {
  description = "List of insight selectors"
  type = list(object({
    insight_type = string
  }))
  default = []
}

variable "advanced_event_selectors" {
  description = "List of advanced event selectors"
  type = list(object({
    name = string
    field_selectors = list(object({
      field           = string
      equals          = optional(list(string))
      not_equals      = optional(list(string))
      starts_with     = optional(list(string))
      not_starts_with = optional(list(string))
      ends_with       = optional(list(string))
      not_ends_with   = optional(list(string))
    }))
  }))
  default = []
}

variable "tags" {
  description = "Tags to apply to resources"
  type        = map(string)
  default     = {}
}