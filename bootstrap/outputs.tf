# Bootstrap Outputs

output "region" {
  description = "AWS region"
  value       = var.region
}

output "environment" {
  description = "Deployment environment"
  value       = var.environment
}

output "project" {
  description = "Project name"
  value       = var.project
}