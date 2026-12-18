terraform {
  required_version = ">= 1.10.0"
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.0"
    }
  }

  # The platform's shared state bucket, this repo's prefix. Credentials come from AWS_PROFILE=blog-dns.
  # use_lockfile is S3-native state locking, so no DynamoDB table.
  backend "s3" {
    bucket       = "nbryant-tfstate"
    key          = "blog/dns/terraform.tfstate"
    region       = "us-east-1"
    encrypt      = true
    use_lockfile = true
  }
}

# Runs as the blog-dns role, which can only change records in this zone.
provider "aws" {
  region              = var.region
  profile             = var.aws_profile
  allowed_account_ids = var.account_id == null ? null : [var.account_id]
}
