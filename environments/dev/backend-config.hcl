# Development Environment Backend Configuration
bucket         = "terraform-state-dev-multiaccount-infra"
key            = "dev/terraform.tfstate"
region         = "us-west-2"
encrypt        = true
dynamodb_table = "terraform-locks-dev"