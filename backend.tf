# terraform {
#   backend "s3" {
#     bucket         = "tfstate-final-805370708030"
#     key            = "final/terraform.tfstate"
#     region         = "eu-central-1"
#     dynamodb_table = "terraform-locks"
#     encrypt        = true
#   }
# }
