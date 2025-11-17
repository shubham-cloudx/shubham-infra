# QA Environment Backend Configuration
bucket         = "terraform-state-qa-multiaccount-infra"
key            = "qa/terraform.tfstate"
region         = "us-west-2"
encrypt        = true
dynamodb_table = "terraform-locks-qa"