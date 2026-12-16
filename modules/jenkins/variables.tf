variable "region" {}
variable "cluster_name" {}
variable "cluster_endpoint" {}
variable "cluster_ca" {}
variable "oidc_provider_arn" {}
variable "oidc_provider_url" {}
variable "admin_password" { sensitive = true }
