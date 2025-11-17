# KMS Module Variables

variable "name_prefix" {
  description = "Prefix for resource names"
  type        = string
}

variable "description" {
  description = "Description of the KMS key"
  type        = string
  default     = "KMS key for encryption"
}

variable "key_usage" {
  description = "Specifies the intended use of the key"
  type        = string
  default     = "ENCRYPT_DECRYPT"
}

variable "customer_master_key_spec" {
  description = "Specifies whether the key contains a symmetric key or an asymmetric key pair"
  type        = string
  default     = "SYMMETRIC_DEFAULT"
}

variable "key_spec" {
  description = "Describes the type of key material in the CMK"
  type        = string
  default     = "SYMMETRIC_DEFAULT"
}

variable "origin" {
  description = "The source of the key material for the CMK"
  type        = string
  default     = "AWS_KMS"
}

variable "multi_region" {
  description = "Indicates whether the KMS key is a multi-Region key"
  type        = bool
  default     = false
}

variable "deletion_window_in_days" {
  description = "Duration in days after which the key is deleted after destruction of the resource"
  type        = number
  default     = 7
}

variable "is_enabled" {
  description = "Specifies whether the key is enabled"
  type        = bool
  default     = true
}

variable "enable_key_rotation" {
  description = "Specifies whether key rotation is enabled"
  type        = bool
  default     = true
}

variable "key_policy" {
  description = "A valid policy JSON document for the KMS key"
  type        = string
  default     = ""
}

variable "enable_cross_account_access" {
  description = "Enable cross-account access to the KMS key"
  type        = bool
  default     = false
}

variable "cross_account_principals" {
  description = "List of cross-account principals that can access the key"
  type        = list(string)
  default     = []
}

variable "allowed_regions" {
  description = "List of regions where the key can be used"
  type        = list(string)
  default     = []
}

variable "enable_cloudtrail_access" {
  description = "Enable CloudTrail access to the KMS key"
  type        = bool
  default     = false
}

variable "cloudtrail_arns" {
  description = "List of CloudTrail ARNs that can use the key"
  type        = list(string)
  default     = []
}

variable "enable_cloudwatch_access" {
  description = "Enable CloudWatch Logs access to the KMS key"
  type        = bool
  default     = false
}

variable "enable_s3_access" {
  description = "Enable S3 service access to the KMS key"
  type        = bool
  default     = false
}

variable "create_s3_key" {
  description = "Create a separate KMS key for S3"
  type        = bool
  default     = false
}

variable "create_cloudwatch_key" {
  description = "Create a separate KMS key for CloudWatch"
  type        = bool
  default     = false
}

variable "additional_policy_statements" {
  description = "Additional policy statements for the KMS key"
  type = list(object({
    sid       = optional(string)
    effect    = string
    principals = optional(list(object({
      type        = string
      identifiers = list(string)
    })))
    actions   = list(string)
    resources = list(string)
    condition = optional(list(object({
      test     = string
      variable = string
      values   = list(string)
    })))
  }))
  default = []
}

variable "tags" {
  description = "Tags to apply to resources"
  type        = map(string)
  default     = {}
}