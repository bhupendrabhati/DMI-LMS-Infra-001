# Dev Environment Outputs

output "ec2_instance_id" {
  description = "EC2 instance ID"
  value       = module.compute.instance_id
}

output "ec2_public_ip" {
  description = "EC2 instance public IP address"
  value       = module.compute.public_ip
  sensitive   = true
}

output "ec2_public_dns" {
  description = "EC2 instance public DNS"
  value       = module.compute.public_dns
}

output "ec2_private_ip" {
  description = "EC2 instance private IP address"
  value       = module.compute.private_ip
}

output "ssh_command" {
  description = "SSH command to connect to EC2 instance"
  value       = "ssh -i ${var.private_key_path} ubuntu@${module.compute.public_ip}"
}

output "moodle_url" {
  description = "URL to access Moodle application"
  value       = "http://${module.compute.public_ip}/${var.moodle_directory}/"
}

output "db_endpoint" {
  description = "Aurora database endpoint"
  value       = module.database.cluster_endpoint
}

output "db_port" {
  description = "Aurora database port"
  value       = module.database.cluster_port
}

output "db_secret_arn" {
  description = "ARN of the Aurora-managed database secret in Secrets Manager"
  value       = module.database.master_user_secret_arn
  sensitive   = true
}

output "admin_secret_arn" {
  description = "ARN of the admin secret in Secrets Manager"
  value       = module.secrets.admin_secret_arn
  sensitive   = true
}

output "vpc_id" {
  description = "VPC ID"
  value       = module.networking.vpc_id
}

output "subnet_id" {
  description = "Public subnet ID"
  value       = module.networking.subnet_id
}

output "security_group_id" {
  description = "EC2 security group ID"
  value       = module.networking.security_group_id
}

output "db_security_group_id" {
  description = "Database security group ID"
  value       = module.database.security_group_id
}

output "iam_role_arn" {
  description = "IAM role ARN for EC2 instance"
  value       = module.iam.role_arn
  sensitive   = true
}

output "instance_profile_name" {
  description = "IAM instance profile name"
  value       = module.iam.instance_profile_name
  sensitive   = true
}

output "cloudwatch_log_group" {
  description = "CloudWatch log group name"
  value       = module.monitoring.log_group_name
}

output "cloudwatch_alarm_arn" {
  description = "CloudWatch alarm ARN"
  value       = module.monitoring.alarm_arn
}