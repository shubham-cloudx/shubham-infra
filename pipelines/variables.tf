# Pipeline Variables

variable "aws_region" {
  description = "AWS region for the pipeline infrastructure"
  type        = string
  default     = "us-west-2"
}

variable "dev_account_id" {
  description = "AWS Account ID for DEV environment"
  type        = string
}

variable "qa_account_id" {
  description = "AWS Account ID for QA environment"
  type        = string
}

variable "staging_account_id" {
  description = "AWS Account ID for STAGING environment"
  type        = string
}

variable "prod_account_id" {
  description = "AWS Account ID for PROD environment"
  type        = string
}

variable "cross_account_external_id" {
  description = "External ID for cross-account role assumption"
  type        = string
  default     = "terraform-pipeline-external-id"
}

variable "source_branch_name" {
  description = "Source branch name for pipeline triggers"
  type        = string
  default     = "main"
}

variable "approval_sns_topic_arn" {
  description = "SNS Topic ARN for pipeline approvals"
  type        = string
  default     = ""
}