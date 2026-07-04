# Compute Module Variables

variable "name_prefix" {
  description = "Prefix for resource names"
  type        = string

  validation {
    condition     = length(var.name_prefix) > 0
    error_message = "Name prefix is required."
  }
}

variable "aws_region" {
  description = "AWS region for resources"
  type        = string
}

variable "subnet_id" {
  description = "Subnet ID for EC2 instance"
  type        = string

  validation {
    condition     = length(var.subnet_id) > 0
    error_message = "Subnet ID is required."
  }
}

variable "security_group_id" {
  description = "Security group ID for EC2 instance"
  type        = string

  validation {
    condition     = length(var.security_group_id) > 0
    error_message = "Security group ID is required."
  }
}

variable "instance_type" {
  description = "EC2 instance type"
  type        = string
  default     = "t4g.small"

  //validation {
  //  condition     = can(regex("^[a-z0-9]+\\.[a-z]+$", var.instance_type))
  //  error_message = "Instance type must be a valid AWS instance type."
  //}
  validation {
  condition     = can(regex("^t[0-9]+[a-z]*\\.[a-z]+$", var.instance_type))
  error_message = "Instance type must be a valid AWS instance type."
  }
}

variable "key_name" {
  description = "SSH key pair name"
  type        = string

  validation {
    condition     = length(var.key_name) > 0
    error_message = "Key name is required."
  }
}

variable "root_volume_size" {
  description = "Size of root EBS volume in GB"
  type        = number
  default     = 20

  validation {
    condition     = var.root_volume_size >= 8 && var.root_volume_size <= 16384
    error_message = "Root volume size must be between 8 and 16384 GB."
  }
}

variable "iam_instance_profile" {
  description = "IAM instance profile name"
  type        = string

  validation {
    condition     = length(var.iam_instance_profile) > 0
    error_message = "IAM instance profile is required."
  }
}

variable "db_endpoint" {
  description = "Database endpoint for user data script"
  type        = string

  validation {
    condition     = length(var.db_endpoint) > 0
    error_message = "Database endpoint is required."
  }
}

variable "db_port" {
  description = "Database port for user data script"
  type        = string
  default     = "3306"

  validation {
    condition     = can(tonumber(var.db_port))
    error_message = "Database port must be a numeric value."
  }
}

variable "db_secret_arn" {
  description = "Database secret ARN for user data script"
  type        = string

  validation {
    condition     = length(var.db_secret_arn) > 0
    error_message = "Database secret ARN is required."
  }
}

variable "moodle_branch" {
  description = "Moodle Git branch to checkout"
  type        = string
  default     = "MOODLE_502_STABLE"

  validation {
    condition     = length(var.moodle_branch) > 0
    error_message = "Moodle branch is required."
  }
}

variable "moodle_directory" {
  description = "Directory name for Moodle installation"
  type        = string
  default     = "dmi-lms"

  validation {
    condition     = can(regex("^[a-zA-Z0-9_-]+$", var.moodle_directory))
    error_message = "Moodle directory must contain only alphanumeric characters, hyphens, and underscores."
  }
}

variable "tags" {
  description = "Tags to apply to all resources"
  type        = map(string)
  default     = {}
}