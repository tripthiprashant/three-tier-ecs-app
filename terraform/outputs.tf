# Terraform Outputs

# Network Outputs
output "vpc_id" {
  description = "VPC ID"
  value       = module.networking.vpc_id
}

output "public_subnet_ids" {
  description = "Public subnet IDs"
  value       = module.networking.public_subnet_ids
}

output "private_app_subnet_ids" {
  description = "Private application subnet IDs"
  value       = module.networking.private_app_subnet_ids
}

output "private_db_subnet_ids" {
  description = "Private database subnet IDs"
  value       = module.networking.private_db_subnet_ids
}

# ECR Outputs
output "frontend_ecr_repository_url" {
  description = "Frontend ECR repository URL"
  value       = module.ecr.frontend_repository_url
}

output "backend_ecr_repository_url" {
  description = "Backend ECR repository URL"
  value       = module.ecr.backend_repository_url
}

# ALB Outputs
output "alb_dns_name" {
  description = "Application Load Balancer DNS name - Use this to access the application"
  value       = module.alb.alb_dns_name
}

output "application_url" {
  description = "Complete application URL"
  value       = "http://${module.alb.alb_dns_name}"
}

# ECS Outputs
output "ecs_cluster_name" {
  description = "ECS cluster name"
  value       = module.ecs.ecs_cluster_name
}

output "frontend_service_name" {
  description = "Frontend ECS service name"
  value       = module.ecs.frontend_service_name
}

output "backend_service_name" {
  description = "Backend ECS service name"
  value       = module.ecs.backend_service_name
}

# RDS Outputs
output "rds_endpoint" {
  description = "RDS instance endpoint"
  value       = module.rds.db_instance_endpoint
  sensitive   = true
}

output "database_name" {
  description = "Database name"
  value       = module.rds.db_name
}

output "db_secret_name" {
  description = "Database credentials secret name in Secrets Manager"
  value       = module.rds.db_secret_name
}

# IAM Outputs
output "github_actions_role_arn" {
  description = "GitHub Actions IAM role ARN - Configure this in GitHub repository"
  value       = module.iam.github_actions_role_arn
}

output "ecs_task_execution_role_arn" {
  description = "ECS task execution role ARN"
  value       = module.iam.ecs_task_execution_role_arn
}

# Monitoring Outputs
output "sns_topic_arn" {
  description = "SNS topic ARN for alerts"
  value       = module.monitoring.sns_topic_arn
}

output "sns_topic_name" {
  description = "SNS topic name"
  value       = module.monitoring.sns_topic_name
}

# Deployment Instructions
output "deployment_instructions" {
  description = "Next steps after Terraform apply"
  value       = <<-EOT
  
  ✓ Infrastructure provisioned successfully!
  
  Next steps:
  
  1. CONFIRM SNS EMAIL SUBSCRIPTION:
     Check your email (${var.alarm_email}) and confirm the SNS subscription
  
  2. BUILD AND PUSH DOCKER IMAGES:
     
     Frontend:
     cd app/frontend
     docker build -t ${module.ecr.frontend_repository_url}:latest .
     aws ecr get-login-password --region ${var.aws_region} | docker login --username AWS --password-stdin ${module.ecr.frontend_repository_url}
     docker push ${module.ecr.frontend_repository_url}:latest
     
     Backend:
     cd app/backend
     docker build -t ${module.ecr.backend_repository_url}:latest .
     aws ecr get-login-password --region ${var.aws_region} | docker login --username AWS --password-stdin ${module.ecr.backend_repository_url}
     docker push ${module.ecr.backend_repository_url}:latest
  
  3. CONFIGURE GITHUB ACTIONS:
     Add these repository variables in GitHub:
     - AWS_REGION: ${var.aws_region}
     - AWS_ROLE_ARN: ${module.iam.github_actions_role_arn}
     - ECS_CLUSTER: ${module.ecs.ecs_cluster_name}
     - FRONTEND_SERVICE: ${module.ecs.frontend_service_name}
     - BACKEND_SERVICE: ${module.ecs.backend_service_name}
     - FRONTEND_ECR_REPO: ${module.ecr.frontend_repository_url}
     - BACKEND_ECR_REPO: ${module.ecr.backend_repository_url}
  
  4. ACCESS YOUR APPLICATION:
     ${module.alb.alb_dns_name}
  
  EOT
}
