# Secrets Module Outputs

output "db_secret_arn" {
  description = "ARN of the database secret"
  value       = aws_secretsmanager_secret.db_secret.arn
}

output "db_secret_name" {
  description = "Name of the database secret"
  value       = aws_secretsmanager_secret.db_secret.name
}

output "admin_secret_arn" {
  description = "ARN of the admin secret"
  value       = aws_secretsmanager_secret.admin_secret.arn
}

output "admin_secret_name" {
  description = "Name of the admin secret"
  value       = aws_secretsmanager_secret.admin_secret.name
}