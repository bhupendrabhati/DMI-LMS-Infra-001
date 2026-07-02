# Dev Environment Main Configuration

locals {
  name_prefix = "${var.project}-${var.environment}"

  common_tags = {
    Project     = var.project
    Environment = var.environment
    ManagedBy   = "terraform"
    Owner       = "dmi-devops-team"
  }
}

# Networking Module
module "networking" {
  source = "../../modules/networking"

  name_prefix                 = local.name_prefix
  region                      = var.region
  vpc_cidr                    = var.vpc_cidr
  subnet_cidr                 = var.subnet_cidr
  private_subnet_cidr         = var.private_subnet_cidr
  availability_zone           = var.availability_zone
  secondary_availability_zone = var.secondary_availability_zone
  allowed_ssh_cidrs           = var.allowed_ssh_cidrs
  allowed_http_cidrs          = var.allowed_http_cidrs

  tags = local.common_tags
}

# Secrets Module
module "secrets" {
  source = "../../modules/secrets"

  name_prefix = local.name_prefix
  environment = var.environment
  admin_email = var.admin_email

  tags = local.common_tags
}

# Database Module
module "database" {
  source = "../../modules/database"

  name_prefix                = local.name_prefix
  subnet_ids                 = [module.networking.subnet_id, module.networking.private_subnet_id]
  vpc_id                     = module.networking.vpc_id
  ec2_security_group_id      = module.networking.security_group_id
  engine_version             = var.db_engine_version
  min_capacity               = var.db_min_capacity
  max_capacity               = var.db_max_capacity
  backup_retention_period    = var.db_backup_retention
  enable_deletion_protection = var.enable_deletion_protection
  master_username            = var.db_master_username
  skip_final_snapshot        = true
  apply_immediately          = true
  cloudwatch_logs_exports    = ["error", "slowquery", "general"]

  tags = local.common_tags
}

# IAM Module
module "iam" {
  source = "../../modules/iam"

  name_prefix      = local.name_prefix
  db_secret_arn    = module.database.master_user_secret_arn
  admin_secret_arn = module.secrets.admin_secret_arn

  tags = local.common_tags
}

# Compute Module
module "compute" {
  source = "../../modules/compute"

  name_prefix          = local.name_prefix
  aws_region           = var.region
  subnet_id            = module.networking.subnet_id
  security_group_id    = module.networking.security_group_id
  instance_type        = var.instance_type
  key_name             = var.key_name
  root_volume_size     = var.root_volume_size
  iam_instance_profile = module.iam.instance_profile_name
  db_endpoint          = module.database.cluster_endpoint
  db_port              = module.database.cluster_port
  db_secret_arn        = module.database.master_user_secret_arn
  moodle_branch        = var.moodle_branch
  moodle_directory     = var.moodle_directory

  tags = local.common_tags

  depends_on = [module.database, module.iam]
}

# Monitoring Module
module "monitoring" {
  source = "../../modules/monitoring"

  name_prefix     = local.name_prefix
  ec2_instance_id = module.compute.instance_id
  cpu_threshold   = var.cloudwatch_alarm_cpu_threshold
  sns_topic_arn   = var.sns_topic_arn

  tags = local.common_tags

  depends_on = [module.compute]
}