# Bootstrap Variables

variable "region" {
  description = "AWS region for resources"
  type        = string
  default     = "eu-north-1"

  validation {
    condition     = can(regex("^(us|eu|ap|sa|ca|me|af)-[a-z]+-[0-9]+$", var.region))
    error_message = "Region must be a valid AWS region."
  }
}

variable "environment" {
  description = "Deployment environment"
  type        = string
  default     = "bootstrap"

  validation {
    condition     = contains(["bootstrap", "dev", "staging", "prod"], var.environment)
    error_message = "Environment must be one of: bootstrap, dev, staging, prod."
  }
}

variable "project" {
  description = "Project name for resource tagging"
  type        = string
  default     = "dmi-lms"

  validation {
    condition     = length(var.project) > 0 && length(var.project) <= 64
    error_message = "Project name must be between 1 and 64 characters."
  }
}