variable "vpc_id" {}
variable "vpc_cidr" {}
variable "subnet_ids" { type = list(string) }
variable "db_name" {}
variable "db_username" {}
variable "db_password" { sensitive = true }
variable "use_aurora" { default = false }
