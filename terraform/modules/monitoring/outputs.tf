# Monitoring Module Outputs

output "sns_topic_arn" {
  description = "SNS topic ARN for alerts"
  value       = aws_sns_topic.alerts.arn
}

output "sns_topic_name" {
  description = "SNS topic name"
  value       = aws_sns_topic.alerts.name
}

output "frontend_cpu_alarm_arn" {
  description = "Frontend CPU alarm ARN"
  value       = aws_cloudwatch_metric_alarm.frontend_cpu.arn
}

output "backend_cpu_alarm_arn" {
  description = "Backend CPU alarm ARN"
  value       = aws_cloudwatch_metric_alarm.backend_cpu.arn
}
