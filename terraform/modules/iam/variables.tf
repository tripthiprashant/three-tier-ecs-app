# IAM Module Variables

variable "project_name" {
  description = "Project name for resource naming"
  type        = string
}

variable "environment" {
  description = "Environment name"
  type        = string
}

variable "aws_region" {
  description = "AWS region"
  type        = string
}

variable "frontend_ecr_repository_arn" {
  description = "Frontend ECR repository ARN"
  type        = string
}

variable "backend_ecr_repository_arn" {
  description = "Backend ECR repository ARN"
  type        = string
}

variable "db_secret_arn" {
  description = "Database secret ARN in Secrets Manager"
  type        = string
}
