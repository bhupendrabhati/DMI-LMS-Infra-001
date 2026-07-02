# Database Module Main Configuration

locals {
  cluster_name        = "${var.name_prefix}-aurora-cluster"
  instance_name       = "${var.name_prefix}-aurora-instance"
  subnet_group_name   = "${var.name_prefix}-db-subnet-group"
  security_group_name = "${var.name_prefix}-db-sg"
}

# DB Subnet Group
resource "aws_db_subnet_group" "main" {
  name       = local.subnet_group_name
  subnet_ids = var.subnet_ids

  tags = merge(var.tags, {
    Name = local.subnet_group_name
  })
}

# Database Security Group
resource "aws_security_group" "database" {
  name        = local.security_group_name
  description = "Security group for DMI-LMS Aurora database"
  vpc_id      = var.vpc_id

  ingress {
    description     = "MySQL/Aurora access from EC2"
    from_port       = 3306
    to_port         = 3306
    protocol        = "tcp"
    security_groups = [var.ec2_security_group_id]
  }

  egress {
    description = "Allow all outbound traffic"
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = merge(var.tags, {
    Name = local.security_group_name
  })
}

# Aurora Serverless v2 Cluster
resource "aws_rds_cluster" "main" {
  cluster_identifier           = local.cluster_name
  engine                       = "aurora-mysql"
  engine_version               = var.engine_version
  master_username              = var.master_username
  manage_master_user_password  = true
  database_name                = var.database_name
  storage_encrypted            = true
  skip_final_snapshot          = var.skip_final_snapshot
  deletion_protection          = var.enable_deletion_protection
  backup_retention_period      = var.backup_retention_period
  preferred_backup_window      = "03:00-04:00"
  preferred_maintenance_window = "sun:04:00-sun:05:00"

  enabled_cloudwatch_logs_exports = var.cloudwatch_logs_exports

  apply_immediately = var.apply_immediately

  serverlessv2_scaling_configuration {
    min_capacity = var.min_capacity
    max_capacity = var.max_capacity
  }

  db_subnet_group_name   = aws_db_subnet_group.main.name
  vpc_security_group_ids = [aws_security_group.database.id]

  tags = merge(var.tags, {
    Name = local.cluster_name
  })
}

# Aurora Serverless v2 Instance
resource "aws_rds_cluster_instance" "main" {
  cluster_identifier = aws_rds_cluster.main.id
  identifier         = local.instance_name
  instance_class     = "db.serverless"
  engine             = aws_rds_cluster.main.engine
  engine_version     = aws_rds_cluster.main.engine_version

  tags = merge(var.tags, {
    Name = local.instance_name
  })
}