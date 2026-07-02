# Database Module Outputs

output "cluster_id" {
  description = "Aurora cluster ID"
  value       = aws_rds_cluster.main.id
}

output "cluster_arn" {
  description = "Aurora cluster ARN"
  value       = aws_rds_cluster.main.arn
}

output "cluster_endpoint" {
  description = "Aurora cluster endpoint"
  value       = aws_rds_cluster.main.endpoint
}

output "cluster_reader_endpoint" {
  description = "Aurora cluster reader endpoint"
  value       = aws_rds_cluster.main.reader_endpoint
}

output "cluster_port" {
  description = "Aurora cluster port"
  value       = aws_rds_cluster.main.port
}

output "cluster_master_username" {
  description = "Master username for Aurora cluster"
  value       = aws_rds_cluster.main.master_username
}

output "security_group_id" {
  description = "Database security group ID"
  value       = aws_security_group.database.id
}

output "subnet_group_name" {
  description = "DB subnet group name"
  value       = aws_db_subnet_group.main.name
}

# Output the ARN of the Aurora-managed secret (from manage_master_user_password = true)
output "master_user_secret_arn" {
  description = "ARN of the Aurora-managed secret containing database credentials (requires manage_master_user_password = true)"
  value       = try(aws_rds_cluster.main.master_user_secret[0].secret_arn, null)
}

output "master_user_secret_version" {
  description = "Version ID of the Aurora-managed secret"
  value       = try(aws_rds_cluster.main.master_user_secret[0].secret_status, null)
}