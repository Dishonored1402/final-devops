variable "cluster_name" {}
variable "subnet_ids" { type = list(string) }
variable "private_subnet_ids" { type = list(string) }
variable "node_instance_type" { default = "t3.medium" }
