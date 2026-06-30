# Bootstrap Backend Configuration
# This file is used for initial backend setup
# For actual deployment, use envs/dev/backend.tf

# Note: This bootstrap configuration creates an S3 bucket for state storage
# Uncomment and configure if you want to use S3 backend

/*
terraform {
  backend "s3" {
    bucket         = "dmi-lms-terraform-state"
    key            = "bootstrap/terraform.tfstate"
    region         = "eu-north-1"
    encrypt        = true
    dynamodb_table = "dmi-lms-terraform-locks"
  }
}
*/

# For local development, no backend configuration is needed
# State will be stored locally