# Generate random password for database
resource "random_password" "db_password" {
  length  = 32
  special = true

  # Characters suitable for RDS MySQL passwords
  override_special = "!#$%&*()-_=+[]{}<>:?"
}

# ==========================================
# Store Database Credentials in Secrets Manager
# ==========================================

resource "aws_secretsmanager_secret" "db_credentials" {
  name_prefix = "${var.project_name}-${var.environment}-db-credentials-"

  description             = "Database credentials for ${var.project_name}"
  recovery_window_in_days = 7

  tags = {
    Name = "${var.project_name}-${var.environment}-db-credentials"
  }
}

resource "aws_secretsmanager_secret_version" "db_credentials" {
  secret_id = aws_secretsmanager_secret.db_credentials.id

  secret_string = jsonencode({
    username = var.db_username
    password = random_password.db_password.result
    engine   = "mysql"
    host     = aws_db_instance.main.address
    port     = aws_db_instance.main.port
    dbname   = var.db_name
  })

  depends_on = [
    aws_db_instance.main
  ]
}

# ==========================================
# DB Subnet Group
# ==========================================

resource "aws_db_subnet_group" "main" {
  name_prefix = "${var.project_name}-${var.environment}-db-subnet-group-"

  subnet_ids = var.db_subnet_ids

  description = "Database subnet group for ${var.project_name}"

  tags = {
    Name = "${var.project_name}-${var.environment}-db-subnet-group"
  }
}

# ==========================================
# RDS Parameter Group
# MySQL 8.4 Parameter Group Family
# ==========================================

resource "aws_db_parameter_group" "main" {
  name_prefix = "${var.project_name}-${var.environment}-mysql-params-"

  # Must match MySQL 8.4 engine
  family      = "mysql8.4"
  description = "Custom MySQL 8.4 parameter group for ${var.project_name}"

  parameter {
    name  = "character_set_server"
    value = "utf8mb4"
  }

  parameter {
    name  = "collation_server"
    value = "utf8mb4_unicode_ci"
  }

  parameter {
    name  = "max_connections"
    value = "100"
  }

  tags = {
    Name = "${var.project_name}-${var.environment}-mysql-params"
  }

  lifecycle {
    create_before_destroy = true
  }
}

# ==========================================
# RDS MySQL Instance
# ==========================================

resource "aws_db_instance" "main" {
  identifier_prefix = "${var.project_name}-${var.environment}-db-"

  # Database engine
  engine         = "mysql"
  engine_version = var.db_engine_version

  # Instance class
  # Configure db_instance_class in terraform.tfvars
  # Example: db.t3.micro, if supported and eligible
  instance_class = var.db_instance_class

  # Storage configuration
  allocated_storage     = 20
  max_allocated_storage = 20
  storage_type          = "gp2"
  storage_encrypted     = true

  # Database configuration
  db_name  = var.db_name
  username = var.db_username
  password = random_password.db_password.result

  # Networking
  db_subnet_group_name   = aws_db_subnet_group.main.name
  parameter_group_name   = aws_db_parameter_group.main.name
  vpc_security_group_ids = [var.db_security_group_id]

  # Single-AZ development database
  multi_az            = false
  publicly_accessible = false

  # Automated backups
  backup_retention_period = 1
  backup_window           = "03:00-04:00"

  # Maintenance window
  maintenance_window = "mon:04:00-mon:05:00"

  # Development environment settings
  skip_final_snapshot = true
  deletion_protection = false

  # Disable Performance Insights
  performance_insights_enabled = false

  # Export only error logs
  enabled_cloudwatch_logs_exports = ["error"]

  tags = {
    Name = "${var.project_name}-${var.environment}-mysql-db"
    Tier = "Database"
  }

  lifecycle {
    ignore_changes = [
      final_snapshot_identifier
    ]
  }
}
