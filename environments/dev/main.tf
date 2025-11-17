# Development Environment Configuration

terraform {
  required_version = ">= 1.0"
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }
}

# Provider configuration for dev account
provider "aws" {
  region = var.aws_region

  assume_role {
    role_arn = var.assume_role_arn
  }

  default_tags {
    tags = {
      Environment   = "dev"
      Project       = "multi-account-infrastructure"
      ManagedBy     = "terraform"
      CostCenter    = "engineering"
      Owner         = "platform-team"
    }
  }
}

# Get availability zones
data "aws_availability_zones" "available" {
  state = "available"
}

# Local variables
locals {
  name_prefix = "multiaccount-dev"
  environment = "dev"

  common_tags = {
    Environment = local.environment
    Project     = "multi-account-infrastructure"
    ManagedBy   = "terraform"
    CostCenter  = "engineering"
    Owner       = "platform-team"
  }

  availability_zones = slice(data.aws_availability_zones.available.names, 0, 3)
}

# VPC Module
module "vpc" {
  source = "../../modules/vpc"

  name_prefix        = local.name_prefix
  vpc_cidr          = var.vpc_cidr
  availability_zones = local.availability_zones

  public_subnet_cidrs  = var.public_subnet_cidrs
  private_subnet_cidrs = var.private_subnet_cidrs
  database_subnet_cidrs = var.database_subnet_cidrs

  create_database_subnets      = var.create_database_subnets
  create_database_route_table  = var.create_database_route_table
  enable_nat_gateway          = var.enable_nat_gateway
  single_nat_gateway          = var.single_nat_gateway
  enable_flow_logs            = var.enable_flow_logs
  flow_logs_retention_days    = var.flow_logs_retention_days

  tags = local.common_tags
}

# KMS Module
module "kms" {
  source = "../../modules/kms"

  name_prefix                    = local.name_prefix
  description                    = "KMS key for ${local.environment} environment"
  enable_key_rotation           = true
  deletion_window_in_days       = 7
  enable_cross_account_access   = false
  enable_cloudtrail_access      = true
  enable_cloudwatch_access      = true
  enable_s3_access              = true
  create_s3_key                 = true
  create_cloudwatch_key         = true
  allowed_regions               = [var.aws_region]

  tags = local.common_tags
}

# CloudTrail Module
module "cloudtrail" {
  source = "../../modules/cloudtrail"

  name_prefix                    = local.name_prefix
  s3_bucket_name                = "${local.name_prefix}-cloudtrail-logs-${random_id.bucket_suffix.hex}"
  s3_key_prefix                 = "cloudtrail-logs/"
  include_global_service_events = true
  is_multi_region_trail         = true
  enable_logging                = true
  enable_log_file_validation    = true
  kms_key_id                    = module.kms.key_arn

  create_s3_bucket              = true
  s3_force_destroy              = true
  enable_lifecycle              = true
  lifecycle_expiration_days     = var.cloudtrail_log_retention_days

  enable_cloudwatch_logs        = false

  tags = local.common_tags

  depends_on = [module.kms]
}

# CloudWatch Module
module "cloudwatch" {
  source = "../../modules/cloudwatch"

  name_prefix = local.name_prefix

  log_groups = [
    {
      name              = "/aws/lambda/${local.name_prefix}"
      retention_in_days = 14
      kms_key_id        = module.kms.cloudwatch_key_arn
    },
    {
      name              = "/aws/apigateway/${local.name_prefix}"
      retention_in_days = 14
      kms_key_id        = module.kms.cloudwatch_key_arn
    }
  ]

  create_sns_topic = true
  sns_kms_key_id   = module.kms.key_arn

  sns_subscriptions = var.cloudwatch_alarm_email != "" ? [
    {
      protocol      = "email"
      endpoint      = var.cloudwatch_alarm_email
      filter_policy = ""
    }
  ] : []

  tags = local.common_tags

  depends_on = [module.kms]
}

# Security Groups
resource "aws_security_group" "alb" {
  name        = "${local.name_prefix}-alb-sg"
  description = "Security group for Application Load Balancer"
  vpc_id      = module.vpc.vpc_id

  ingress {
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
    description = "HTTP"
  }

  ingress {
    from_port   = 443
    to_port     = 443
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
    description = "HTTPS"
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
    description = "All outbound traffic"
  }

  tags = merge(local.common_tags, {
    Name = "${local.name_prefix}-alb-sg"
    Type = "SecurityGroup"
  })
}

resource "aws_security_group" "app" {
  name        = "${local.name_prefix}-app-sg"
  description = "Security group for application instances"
  vpc_id      = module.vpc.vpc_id

  ingress {
    from_port       = 80
    to_port         = 80
    protocol        = "tcp"
    security_groups = [aws_security_group.alb.id]
    description     = "HTTP from ALB"
  }

  ingress {
    from_port       = 443
    to_port         = 443
    protocol        = "tcp"
    security_groups = [aws_security_group.alb.id]
    description     = "HTTPS from ALB"
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
    description = "All outbound traffic"
  }

  tags = merge(local.common_tags, {
    Name = "${local.name_prefix}-app-sg"
    Type = "SecurityGroup"
  })
}

# ALB Module (optional, only if needed)
module "alb" {
  count = var.create_alb ? 1 : 0

  source = "../../modules/alb"

  name_prefix         = local.name_prefix
  vpc_id             = module.vpc.vpc_id
  subnet_ids         = module.vpc.public_subnet_ids
  security_group_ids = [aws_security_group.alb.id]

  internal                        = false
  enable_deletion_protection      = false
  enable_cross_zone_load_balancing = true
  enable_http2                    = true
  drop_invalid_header_fields      = true
  preserve_host_header            = true
  idle_timeout                    = 60

  create_http_listener  = true
  create_https_listener = false  # Set to true when you have SSL certificate

  target_type = "instance"

  tags = local.common_tags
}

# Random ID for unique resource naming
resource "random_id" "bucket_suffix" {
  byte_length = 8
}