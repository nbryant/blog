terraform {
  required_version = ">= 1.10.0"
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.0"
    }
  }
}

# Applied by Nathan with his admin profile, never by an agent or CI: this stack
# creates the role that everything else runs as. Its state is local and gitignored
# (see ../README.md for why and how to rebuild it).
provider "aws" {
  region              = var.region
  profile             = var.aws_profile == "" ? null : var.aws_profile
  allowed_account_ids = var.account_id == null ? null : [var.account_id]

  default_tags {
    tags = {
      "managed-by" = "opentofu"
      "stack"      = "nbryant/blog/infra/bootstrap"
    }
  }
}
