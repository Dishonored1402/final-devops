variable "region" { default = "eu-central-1" }
variable "state_bucket_name" {}
variable "lock_table_name" { default = "terraform-locks" }
variable "cluster_name" { default = "final-eks" }
variable "repo_url" {}
variable "repo_branch" { default = "final-project" }
variable "db_password" { sensitive = true }
variable "jenkins_admin_password" { sensitive = true }
variable "grafana_admin_password" { sensitive = true }
