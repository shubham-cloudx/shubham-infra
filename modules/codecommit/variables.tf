variable "repository_name" {
  description = "Name of the CodeCommit repository"
  type        = string
}

variable "description" {
  description = "Description of the repository"
  type        = string
  default     = ""
}

variable "triggers" {
  description = "List of repository triggers"
  type = list(object({
    name            = string
    events          = list(string)
    destination_arn = string
    branches        = list(string)
    custom_data     = string
  }))
  default = []
}

variable "tags" {
  description = "Tags to apply to resources"
  type        = map(string)
  default     = {}
}