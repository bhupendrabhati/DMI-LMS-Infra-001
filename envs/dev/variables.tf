# Dev Environment Variables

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
  default     = "dev"

  validation {
    condition     = contains(["dev", "staging", "prod"], var.environment)
    error_message = "Environment must be one of: dev, staging, prod."
  }
}

variable "project" {
  description = "Project name for resource naming and tagging"
  type        = string
  default     = "dmi-lms"

  validation {
    condition     = length(var.project) > 0 && length(var.project) <= 64
    error_message = "Project name must be between 1 and 64 characters."
  }
}

variable "key_name" {
  description = "SSH key pair name for EC2 instance"
  type        = string

  validation {
    condition     = length(var.key_name) > 0
    error_message = "Key name is required."
  }
}

variable "private_key_path" {
  description = "Local filesystem path to the SSH private key (.pem) file"
  type        = string
  default     = "~/.ssh/dmi-lms-dev-key.pem"
}

variable "vpc_cidr" {
  description = "CIDR block for VPC"
  type        = string
  default     = "10.0.0.0/16"

  validation {
    condition     = can(cidrhost(var.vpc_cidr, 0))
    error_message = "VPC CIDR must be a valid IPv4 CIDR block."
  }
}

variable "subnet_cidr" {
  description = "CIDR block for public subnet"
  type        = string
  default     = "10.0.1.0/24"

  validation {
    condition     = can(cidrhost(var.subnet_cidr, 0))
    error_message = "Subnet CIDR must be a valid IPv4 CIDR block."
  }
}

variable "availability_zone" {
  description = "Availability zone for public subnet"
  type        = string
  default     = "eu-north-1a"

  validation {
    condition     = can(regex("^[a-z]{2}-[a-z]+-[0-9][a-z]$", var.availability_zone))
    error_message = "Availability zone must be in format: region-letter (e.g., eu-north-1a)."
  }
}

variable "secondary_availability_zone" {
  description = "Availability zone for private subnet (must differ from primary)"
  type        = string
  default     = "eu-north-1b"

  validation {
    condition     = can(regex("^[a-z]{2}-[a-z]+-[0-9][a-z]$", var.secondary_availability_zone))
    error_message = "Availability zone must be in format: region-letter (e.g., eu-north-1b)."
  }
}

variable "private_subnet_cidr" {
  description = "CIDR block for private subnet"
  type        = string
  default     = "10.0.2.0/24"

  validation {
    condition     = can(cidrhost(var.private_subnet_cidr, 0))
    error_message = "Private subnet CIDR must be a valid IPv4 CIDR block."
  }
}

variable "instance_type" {
  description = "EC2 instance type"
  type        = string
  default     = "t4g.small"

  //validation {
  //  condition     = can(regex("^t[0-9]+\\.[a-z]+$", var.instance_type))
  //  error_message = "Instance type must be a valid AWS instance type."
  //}
  validation {
    condition     = can(regex("^t[0-9]+[a-z]*\\.[a-z]+$", var.instance_type))
    error_message = "Instance type must be a valid AWS instance type."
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

variable "db_engine_version" {
  description = "Aurora MySQL engine version"
  type        = string
  default     = "8.0.mysql_aurora.3.05.2"

  validation {
    condition     = length(var.db_engine_version) > 0
    error_message = "Database engine version is required."
  }
}

variable "db_min_capacity" {
  description = "Minimum Aurora Serverless v2 capacity (ACUs)"
  type        = number
  default     = 0.5

  validation {
    condition     = contains([0.5, 1, 2, 4, 8, 16, 32, 64, 128, 192, 256, 384], var.db_min_capacity)
    error_message = "Min capacity must be a valid Aurora Serverless v2 ACU value."
  }
}

variable "db_max_capacity" {
  description = "Maximum Aurora Serverless v2 capacity (ACUs)"
  type        = number
  default     = 2.0

  validation {
    condition     = contains([0.5, 1, 2, 4, 8, 16, 32, 64, 128, 192, 256, 384], var.db_max_capacity)
    error_message = "Max capacity must be a valid Aurora Serverless v2 ACU value."
  }
}

variable "db_backup_retention" {
  description = "Number of days to retain automated backups"
  type        = number
  default     = 7

  validation {
    condition     = var.db_backup_retention >= 1 && var.db_backup_retention <= 35
    error_message = "Backup retention must be between 1 and 35 days."
  }
}

variable "enable_deletion_protection" {
  description = "Enable deletion protection for Aurora cluster"
  type        = bool
  default     = false
}

variable "db_master_username" {
  description = "Master username for Aurora cluster (avoid reserved names like 'admin')"
  type        = string
  default     = "dmi_admin"

  validation {
    condition     = length(var.db_master_username) > 0
    error_message = "Database master username is required."
  }
}

variable "admin_email" {
  description = "Email address for Moodle admin account"
  type        = string
  default     = "admin@dmi.example.com"

  validation {
    condition     = can(regex("^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\\.[a-zA-Z]{2,}$", var.admin_email))
    error_message = "Admin email must be a valid email address."
  }
}

variable "allowed_ssh_cidrs" {
  description = "CIDR blocks allowed to SSH to EC2 instance"
  type        = list(string)
  default     = ["0.0.0.0/0"]

  validation {
    condition     = length(var.allowed_ssh_cidrs) > 0
    error_message = "At least one SSH CIDR block must be specified."
  }
}

variable "allowed_http_cidrs" {
  description = "CIDR blocks allowed to access HTTP on EC2 instance"
  type        = list(string)
  default     = ["0.0.0.0/0"]

  validation {
    condition     = length(var.allowed_http_cidrs) > 0
    error_message = "At least one HTTP CIDR block must be specified."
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

variable "cloudwatch_alarm_cpu_threshold" {
  description = "CPU utilization threshold for CloudWatch alarm (percentage)"
  type        = number
  default     = 80

  validation {
    condition     = var.cloudwatch_alarm_cpu_threshold > 0 && var.cloudwatch_alarm_cpu_threshold <= 100
    error_message = "CPU threshold must be between 0 and 100."
  }
}

variable "sns_topic_arn" {
  description = "SNS topic ARN for CloudWatch alarm notifications (optional)"
  type        = string
  default     = ""
}