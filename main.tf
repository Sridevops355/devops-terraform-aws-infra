# ============================================================
# Root Configuration
# Project: devops-terraform-aws-infra
# Author:  Srikanth Nannapaneni (sridevops3551)
# Stack:   VPC → Security Groups → S3 → RDS → ECS Fargate
# Region:  ap-southeast-2 (Sydney)
# ============================================================

terraform {
  required_version = ">= 1.5.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }

  backend "s3" {
    bucket         = "devops-terraform-state-sridevops3551"
    key            = "infra/terraform.tfstate"
    region         = "ap-southeast-2"
    encrypt        = true
    dynamodb_table = "terraform-state-lock"
  }
}

provider "aws" {
  region = var.aws_region

  default_tags {
    tags = {
      Project     = "devops-terraform-aws-infra"
      Owner       = "Srikanth Nannapaneni"
      ManagedBy   = "Terraform"
      Environment = var.environment
    }
  }
}

module "vpc" {
  source               = "./modules/vpc"
  environment          = var.environment
  vpc_cidr             = var.vpc_cidr
  availability_zones   = var.availability_zones
  public_subnet_cidrs  = var.public_subnet_cidrs
  private_subnet_cidrs = var.private_subnet_cidrs
}

module "security_groups" {
  source      = "./modules/security-groups"
  environment = var.environment
  vpc_id      = module.vpc.vpc_id
}

module "s3" {
  source      = "./modules/s3"
  environment = var.environment
  bucket_name = "${var.app_name}-${var.environment}-${var.aws_region}"
}

module "rds" {
  source               = "./modules/rds"
  environment          = var.environment
  private_subnet_ids   = module.vpc.private_subnet_ids
  db_security_group_id = module.security_groups.db_security_group_id
  db_name              = var.db_name
  db_username          = var.db_username
  db_password          = var.db_password
  db_instance_class    = var.db_instance_class
}

module "ecs" {
  source                = "./modules/ecs"
  environment           = var.environment
  app_name              = var.app_name
  vpc_id                = module.vpc.vpc_id
  public_subnet_ids     = module.vpc.public_subnet_ids
  private_subnet_ids    = module.vpc.private_subnet_ids
  ecs_security_group_id = module.security_groups.ecs_security_group_id
  alb_security_group_id = module.security_groups.alb_security_group_id
  aws_region            = var.aws_region
  container_image       = var.container_image
  container_port        = var.container_port
  task_cpu              = var.task_cpu
  task_memory           = var.task_memory
  desired_count         = var.desired_count
  db_endpoint           = module.rds.db_endpoint
  s3_bucket_name        = module.s3.bucket_name
}
