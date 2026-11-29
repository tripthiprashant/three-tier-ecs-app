# Main Terraform Configuration

# Data source for current AWS account
data "aws_caller_identity" "current" {}

# Networking Module
module "networking" {
  source = "./modules/networking"

  project_name             = var.project_name
  environment              = var.environment
  vpc_cidr                 = var.vpc_cidr
  availability_zones       = var.availability_zones
  public_subnet_cidrs      = var.public_subnet_cidrs
  private_app_subnet_cidrs = var.private_app_subnet_cidrs
  private_db_subnet_cidrs  = var.private_db_subnet_cidrs
  enable_nat_gateway       = var.enable_nat_gateway
}

# Security Module
module "security" {
  source = "./modules/security"

  project_name            = var.project_name
  environment             = var.environment
  vpc_id                  = module.networking.vpc_id
  vpc_cidr                = module.networking.vpc_cidr
  frontend_container_port = var.frontend_container_port
  backend_container_port  = var.backend_container_port

  depends_on = [module.networking]
}

# ECR Module
module "ecr" {
  source = "./modules/ecr"

  project_name = var.project_name
  environment  = var.environment
}

# RDS Module
module "rds" {
  source = "./modules/rds"

  project_name         = var.project_name
  environment          = var.environment
  db_subnet_ids        = module.networking.private_db_subnet_ids
  db_security_group_id = module.security.rds_security_group_id
  db_instance_class    = var.db_instance_class
  db_allocated_storage = var.db_allocated_storage
  db_engine_version    = var.db_engine_version
  db_name              = var.db_name
  db_username          = var.db_username
  db_multi_az          = var.db_multi_az

  depends_on = [module.networking, module.security]
}

# IAM Module
module "iam" {
  source = "./modules/iam"

  project_name                = var.project_name
  environment                 = var.environment
  aws_region                  = var.aws_region
  frontend_ecr_repository_arn = module.ecr.frontend_repository_arn
  backend_ecr_repository_arn  = module.ecr.backend_repository_arn
  db_secret_arn               = module.rds.db_secret_arn

  depends_on = [module.ecr, module.rds]
}

# ALB Module
module "alb" {
  source = "./modules/alb"

  project_name            = var.project_name
  environment             = var.environment
  vpc_id                  = module.networking.vpc_id
  public_subnet_ids       = module.networking.public_subnet_ids
  alb_security_group_id   = module.security.alb_security_group_id
  frontend_container_port = var.frontend_container_port
  backend_container_port  = var.backend_container_port

  depends_on = [module.networking, module.security]
}

# ECS Module
module "ecs" {
  source = "./modules/ecs"

  project_name                = var.project_name
  environment                 = var.environment
  aws_region                  = var.aws_region
  private_subnet_ids          = module.networking.private_app_subnet_ids
  frontend_security_group_id  = module.security.frontend_ecs_security_group_id
  backend_security_group_id   = module.security.backend_ecs_security_group_id
  frontend_target_group_arn   = module.alb.frontend_target_group_arn
  backend_target_group_arn    = module.alb.backend_target_group_arn
  frontend_ecr_repository_url = module.ecr.frontend_repository_url
  backend_ecr_repository_url  = module.ecr.backend_repository_url
  ecs_task_execution_role_arn = module.iam.ecs_task_execution_role_arn
  ecs_task_role_arn           = module.iam.ecs_task_role_arn
  db_secret_name              = module.rds.db_secret_name
  frontend_container_port     = var.frontend_container_port
  backend_container_port      = var.backend_container_port
  frontend_task_cpu           = var.frontend_task_cpu
  frontend_task_memory        = var.frontend_task_memory
  backend_task_cpu            = var.backend_task_cpu
  backend_task_memory         = var.backend_task_memory
  frontend_desired_count      = var.frontend_desired_count
  backend_desired_count       = var.backend_desired_count

  depends_on = [module.networking, module.security, module.ecr, module.iam, module.alb, module.rds]
}

# Monitoring Module
module "monitoring" {
  source = "./modules/monitoring"

  project_name          = var.project_name
  environment           = var.environment
  ecs_cluster_name      = module.ecs.ecs_cluster_name
  frontend_service_name = module.ecs.frontend_service_name
  backend_service_name  = module.ecs.backend_service_name
  cpu_alarm_threshold   = var.cpu_alarm_threshold
  alarm_email           = var.alarm_email

  depends_on = [module.ecs]
}
