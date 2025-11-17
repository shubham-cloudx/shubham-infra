# Terraform Backend Configuration
# This file configures the S3 backend for remote state storage

terraform {
  backend "s3" {
    # Backend configuration will be provided via backend config files
    # or command line parameters during terraform init
  }
}