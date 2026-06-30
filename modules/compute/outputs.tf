# Compute Module Outputs

output "instance_id" {
  description = "EC2 instance ID"
  value       = aws_instance.main.id
}

output "instance_arn" {
  description = "EC2 instance ARN"
  value       = aws_instance.main.arn
}

output "public_ip" {
  description = "EC2 instance public IP address"
  value       = aws_eip.main.public_ip
}

output "public_dns" {
  description = "EC2 instance public DNS"
  value       = aws_instance.main.public_dns
}

output "private_ip" {
  description = "EC2 instance private IP address"
  value       = aws_instance.main.private_ip
}

output "availability_zone" {
  description = "Availability zone of the instance"
  value       = aws_instance.main.availability_zone
}

output "ami_id" {
  description = "AMI ID used for the instance"
  value       = aws_instance.main.ami
}

output "eip_allocation_id" {
  description = "Elastic IP allocation ID"
  value       = aws_eip.main.id
}