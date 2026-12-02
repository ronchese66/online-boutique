variable "environment" {
  type = string
}

terraform {
  required_version = "= 1.17.2"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "= 6.74.0"
    }
  }
}

provider "aws" {
  region = "us-east-1"

  default_tags {
    tags = {
      Project     = "online-boutique"
      Environment = var.environment
      Owner       = "ronchese"
      ManagedBy   = "Terraform"
    }
  }
}