# Secrets Module Outputs

output "admin_secret_arn" {
  description = "ARN of the admin secret"
  value       = aws_secretsmanager_secret.admin_secret.arn
}

output "admin_secret_name" {
  description = "Name of the admin secret"
  value       = aws_secretsmanager_secret.admin_secret.name
}