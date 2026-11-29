# ECS Module Variables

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

variable "private_subnet_ids" {
  description = "List of private subnet IDs for ECS tasks"
  type        = list(string)
}

variable "frontend_security_group_id" {
  description = "Security group ID for frontend ECS tasks"
  type        = string
}

variable "backend_security_group_id" {
  description = "Security group ID for backend ECS tasks"
  type        = string
}

variable "frontend_target_group_arn" {
  description = "Frontend target group ARN"
  type        = string
}

variable "backend_target_group_arn" {
  description = "Backend target group ARN"
  type        = string
}

variable "frontend_ecr_repository_url" {
  description = "Frontend ECR repository URL"
  type        = string
}

variable "backend_ecr_repository_url" {
  description = "Backend ECR repository URL"
  type        = string
}

variable "ecs_task_execution_role_arn" {
  description = "ECS task execution role ARN"
  type        = string
}

variable "ecs_task_role_arn" {
  description = "ECS task role ARN"
  type        = string
}

variable "db_secret_name" {
  description = "Database secret name in Secrets Manager"
  type        = string
}

variable "frontend_container_port" {
  description = "Frontend container port"
  type        = number
}

variable "backend_container_port" {
  description = "Backend container port"
  type        = number
}

variable "frontend_task_cpu" {
  description = "Frontend task CPU units"
  type        = number
}

variable "frontend_task_memory" {
  description = "Frontend task memory (MB)"
  type        = number
}

variable "backend_task_cpu" {
  description = "Backend task CPU units"
  type        = number
}

variable "backend_task_memory" {
  description = "Backend task memory (MB)"
  type        = number
}

variable "frontend_desired_count" {
  description = "Desired number of frontend tasks"
  type        = number
}

variable "backend_desired_count" {
  description = "Desired number of backend tasks"
  type        = number
}
