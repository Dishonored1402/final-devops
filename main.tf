terraform {
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
    tls = {
      source  = "hashicorp/tls"
      version = "~> 4.0"
    }
  }
}

provider "aws" {
  region = var.region
}

module "s3_backend" {
  source      = "./modules/s3-backend"
  bucket_name = var.state_bucket_name
  table_name  = var.lock_table_name
}

module "vpc" {
  source          = "./modules/vpc"
  vpc_name        = "final-vpc"
  vpc_cidr        = "10.0.0.0/16"
  azs             = ["eu-central-1a", "eu-central-1b"]
  public_subnets  = ["10.0.1.0/24", "10.0.2.0/24"]
  private_subnets = ["10.0.3.0/24", "10.0.4.0/24"]
  cluster_name    = var.cluster_name
}

module "ecr" {
  source   = "./modules/ecr"
  ecr_name = "django-app"
}

module "eks" {
  source             = "./modules/eks"
  cluster_name       = var.cluster_name
  subnet_ids         = concat(module.vpc.public_subnet_ids, module.vpc.private_subnet_ids)
  private_subnet_ids = module.vpc.private_subnet_ids
}

module "rds" {
  source      = "./modules/rds"
  vpc_id      = module.vpc.vpc_id
  vpc_cidr    = module.vpc.vpc_cidr
  subnet_ids  = module.vpc.private_subnet_ids
  db_name     = "appdb"
  db_username = "dbadmin"
  db_password = var.db_password
  use_aurora  = false
}

module "jenkins" {
  source            = "./modules/jenkins"
  region            = var.region
  cluster_name      = var.cluster_name
  cluster_endpoint  = module.eks.cluster_endpoint
  cluster_ca        = module.eks.cluster_ca
  oidc_provider_arn = module.eks.oidc_provider_arn
  oidc_provider_url = module.eks.oidc_provider_url
  admin_password    = var.jenkins_admin_password
}

module "argo_cd" {
  source           = "./modules/argo_cd"
  region           = var.region
  cluster_name     = var.cluster_name
  cluster_endpoint = module.eks.cluster_endpoint
  cluster_ca       = module.eks.cluster_ca
  repo_url         = var.repo_url
  repo_branch      = var.repo_branch
}

module "monitoring" {
  source                 = "./modules/monitoring"
  region                 = var.region
  cluster_name           = var.cluster_name
  cluster_endpoint       = module.eks.cluster_endpoint
  cluster_ca             = module.eks.cluster_ca
  grafana_admin_password = var.grafana_admin_password
}
