# Monitoring Module Variables

variable "name_prefix" {
  description = "Prefix for resource names"
  type        = string

  validation {
    condition     = length(var.name_prefix) > 0
    error_message = "Name prefix is required."
  }
}

variable "ec2_instance_id" {
  description = "EC2 instance ID for monitoring"
  type        = string

  validation {
    condition     = length(var.ec2_instance_id) > 0
    error_message = "EC2 instance ID is required."
  }
}

variable "cpu_threshold" {
  description = "CPU utilization threshold for alarm (percentage)"
  type        = number
  default     = 80

  validation {
    condition     = var.cpu_threshold > 0 && var.cpu_threshold <= 100
    error_message = "CPU threshold must be between 0 and 100."
  }
}

variable "sns_topic_arn" {
  description = "SNS topic ARN for alarm notifications (optional)"
  type        = string
  default     = ""
}

variable "tags" {
  description = "Tags to apply to all resources"
  type        = map(string)
  default     = {}
}