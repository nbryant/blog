variable "region" {
  type    = string
  default = "us-east-1"
}

variable "aws_profile" {
  description = "AWS CLI profile of the person applying this stack (an admin)."
  type        = string
  default     = "admin"
}

variable "account_id" {
  description = "Optional: refuse to run against any other account. Pass with -var; don't commit it."
  type        = string
  default     = null
}

variable "domain" {
  type    = string
  default = "nathanbryant.com"
}

variable "state_bucket" {
  description = "S3 bucket for this repo's OpenTofu state. Must be globally unique."
  type        = string
  default     = "nbryant-blog-tfstate"
}

variable "role_name" {
  type    = string
  default = "blog-dns"
}

variable "trusted_principal_arns" {
  description = <<-EOT
    IAM principals allowed to assume the role. Empty means the account itself, so any
    user or role in it whose own policy allows sts:AssumeRole on this role (admins do;
    the claude-agent user doesn't).
  EOT
  type        = list(string)
  default     = []
}
