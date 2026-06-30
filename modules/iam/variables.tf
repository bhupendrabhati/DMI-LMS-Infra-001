# IAM Module Variables

variable "name_prefix" {
  description = "Prefix for resource names"
  type        = string

  validation {
    condition     = length(var.name_prefix) > 0
    error_message = "Name prefix is required."
  }
}

variable "db_secret_arn" {
  description = "ARN of the database secret in Secrets Manager"
  type        = string

  validation {
    condition     = length(var.db_secret_arn) > 0
    error_message = "Database secret ARN is required."
  }
}

variable "admin_secret_arn" {
  description = "ARN of the admin secret in Secrets Manager"
  type        = string

  validation {
    condition     = length(var.admin_secret_arn) > 0
    error_message = "Admin secret ARN is required."
  }
}

variable "tags" {
  description = "Tags to apply to all resources"
  type        = map(string)
  default     = {}
}