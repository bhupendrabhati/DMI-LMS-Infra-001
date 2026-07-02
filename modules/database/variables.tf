# Database Module Variables

variable "name_prefix" {
  description = "Prefix for resource names"
  type        = string

  validation {
    condition     = length(var.name_prefix) > 0
    error_message = "Name prefix is required."
  }
}

variable "subnet_ids" {
  description = "List of subnet IDs for DB subnet group"
  type        = list(string)

  validation {
    condition     = length(var.subnet_ids) > 0
    error_message = "At least one subnet ID must be provided."
  }
}

variable "vpc_id" {
  description = "VPC ID for security group"
  type        = string

  validation {
    condition     = length(var.vpc_id) > 0
    error_message = "VPC ID is required."
  }
}

variable "ec2_security_group_id" {
  description = "Security group ID of EC2 instance to allow database access"
  type        = string

  validation {
    condition     = length(var.ec2_security_group_id) > 0
    error_message = "EC2 security group ID is required."
  }
}

variable "engine_version" {
  description = "Aurora MySQL engine version"
  type        = string
  default     = "8.0.mysql_aurora.3.05.2"

  validation {
    condition     = length(var.engine_version) > 0
    error_message = "Engine version is required."
  }
}

variable "min_capacity" {
  description = "Minimum Aurora Serverless v2 capacity (ACUs)"
  type        = number
  default     = 0.5

  validation {
    condition     = contains([0.5, 1, 2, 4, 8, 16, 32, 64, 128, 192, 256, 384], var.min_capacity)
    error_message = "Min capacity must be a valid Aurora Serverless v2 ACU value."
  }
}

variable "max_capacity" {
  description = "Maximum Aurora Serverless v2 capacity (ACUs)"
  type        = number
  default     = 2.0

  validation {
    condition     = contains([0.5, 1, 2, 4, 8, 16, 32, 64, 128, 192, 256, 384], var.max_capacity)
    error_message = "Max capacity must be a valid Aurora Serverless v2 ACU value."
  }
}

variable "backup_retention_period" {
  description = "Number of days to retain automated backups"
  type        = number
  default     = 7

  validation {
    condition     = var.backup_retention_period >= 1 && var.backup_retention_period <= 35
    error_message = "Backup retention must be between 1 and 35 days."
  }
}

variable "enable_deletion_protection" {
  description = "Enable deletion protection for Aurora cluster"
  type        = bool
  default     = false
}

variable "master_username" {
  description = "Master username for the Aurora cluster"
  type        = string
  default     = "dmi_admin"

  validation {
    condition     = length(var.master_username) > 0
    error_message = "Master username is required."
  }
}

variable "database_name" {
  description = "Name of the initial database to create"
  type        = string
  default     = "moodle"

  validation {
    condition     = length(var.database_name) > 0
    error_message = "Database name is required."
  }
}

variable "skip_final_snapshot" {
  description = "Skip final snapshot when destroying the cluster"
  type        = bool
  default     = true
}

variable "apply_immediately" {
  description = "Apply changes immediately (true for dev, false for prod to avoid downtime)"
  type        = bool
  default     = true
}

variable "cloudwatch_logs_exports" {
  description = "List of log types to export to CloudWatch"
  type        = list(string)
  default     = ["error", "slowquery", "general"]
}

variable "tags" {
  description = "Tags to apply to all resources"
  type        = map(string)
  default     = {}
}