# Secrets Module Main Configuration
# Note: Database credentials are managed by Aurora (manage_master_user_password = true)
# and stored in a managed secret. The ARN is accessed via the database module output.
# This module only manages application-level secrets (admin credentials).

locals {
  admin_secret_name = "${var.name_prefix}-admin-secret"
}

# Random password for Moodle admin account
resource "random_password" "admin" {
  length           = 24
  special          = true
  override_special = "!@#%^*()"
  min_lower        = 1
  min_upper        = 1
  min_numeric      = 1
  min_special      = 1
}

# Admin Secret for Moodle Administrator
resource "aws_secretsmanager_secret" "admin_secret" {
  name                    = local.admin_secret_name
  description             = "Moodle admin credentials for DMI-LMS ${var.environment} environment"
  recovery_window_in_days = 7

  tags = merge(var.tags, {
    Name = local.admin_secret_name
  })
}

# Admin Secret Value (auto-generated password)
resource "aws_secretsmanager_secret_version" "admin_secret_value" {
  secret_id = aws_secretsmanager_secret.admin_secret.id

  secret_string = jsonencode({
    username = "admin"
    password = random_password.admin.result
    email    = var.admin_email
  })
}