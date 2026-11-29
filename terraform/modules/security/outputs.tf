# Security Module Outputs

output "alb_security_group_id" {
  description = "ALB security group ID"
  value       = aws_security_group.alb.id
}

output "frontend_ecs_security_group_id" {
  description = "Frontend ECS security group ID"
  value       = aws_security_group.frontend_ecs.id
}

output "backend_ecs_security_group_id" {
  description = "Backend ECS security group ID"
  value       = aws_security_group.backend_ecs.id
}

output "rds_security_group_id" {
  description = "RDS security group ID"
  value       = aws_security_group.rds.id
}

output "vpc_endpoints_security_group_id" {
  description = "VPC endpoints security group ID"
  value       = aws_security_group.vpc_endpoints.id
}
