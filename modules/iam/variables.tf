# IAM Module Variables

variable "name_prefix" {
  description = "Prefix for resource names"
  type        = string
}

variable "target_account_ids" {
  description = "List of target AWS account IDs for cross-account deployment"
  type        = list(string)
}

variable "target_account_names" {
  description = "List of target account names (dev, qa, staging, prod)"
  type        = list(string)
}

variable "trusted_account_arns" {
  description = "List of trusted AWS account ARNs that can assume the cross-account role"
  type        = list(string)
}

variable "external_id" {
  description = "External ID for cross-account role assumption"
  type        = string
  default     = ""
}

variable "role_path" {
  description = "Path for IAM roles"
  type        = string
  default     = "/"
}

variable "policy_path" {
  description = "Path for IAM policies"
  type        = string
  default     = "/"
}

variable "max_session_duration" {
  description = "Maximum session duration for cross-account roles (in seconds)"
  type        = number
  default     = 3600
}

variable "artifacts_bucket_arn" {
  description = "ARN of the S3 bucket for pipeline artifacts"
  type        = string
}

variable "codecommit_repository_arn" {
  description = "ARN of the CodeCommit repository"
  type        = string
}

variable "codebuild_project_arns" {
  description = "List of CodeBuild project ARNs"
  type        = list(string)
  default     = []
}

variable "codepipeline_arn" {
  description = "ARN of the CodePipeline"
  type        = string
  default     = ""
}

variable "create_eventbridge_role" {
  description = "Whether to create EventBridge role for CodePipeline"
  type        = bool
  default     = true
}

variable "additional_policy_statements" {
  description = "Additional IAM policy statements for cross-account roles"
  type = list(object({
    Effect   = string
    Action   = list(string)
    Resource = any
    Condition = optional(map(any))
  }))
  default = []
}

variable "tags" {
  description = "Tags to apply to resources"
  type        = map(string)
  default     = {}
}