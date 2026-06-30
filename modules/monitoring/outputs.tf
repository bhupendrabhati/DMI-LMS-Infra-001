# Monitoring Module Outputs

output "log_group_name" {
  description = "CloudWatch log group name"
  value       = aws_cloudwatch_log_group.main.name
}

output "log_group_arn" {
  description = "CloudWatch log group ARN"
  value       = aws_cloudwatch_log_group.main.arn
}

output "alarm_arn" {
  description = "CloudWatch alarm ARN for CPU utilization"
  value       = aws_cloudwatch_metric_alarm.high_cpu.arn
}

output "alarm_name" {
  description = "CloudWatch alarm name for CPU utilization"
  value       = aws_cloudwatch_metric_alarm.high_cpu.alarm_name
}

output "status_check_alarm_arn" {
  description = "CloudWatch alarm ARN for status check"
  value       = aws_cloudwatch_metric_alarm.status_check.arn
}

output "status_check_alarm_name" {
  description = "CloudWatch alarm name for status check"
  value       = aws_cloudwatch_metric_alarm.status_check.alarm_name
}