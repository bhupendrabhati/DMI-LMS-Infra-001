# Dev Environment Backend Configuration

# For production, uncomment and configure S3 backend
/*
terraform {
  backend "s3" {
    bucket         = "dmi-lms-terraform-state"
    key            = "dev/terraform.tfstate"
    region         = "eu-north-1"
    encrypt        = true
    dynamodb_table = "dmi-lms-terraform-locks"
  }
}
*/

# Local backend for development
terraform {
  backend "local" {
    path = "terraform.tfstate"
  }
}