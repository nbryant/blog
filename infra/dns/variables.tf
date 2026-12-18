variable "region" {
  type    = string
  default = "us-east-1"
}

variable "aws_profile" {
  description = "AWS CLI profile. Null uses AWS_PROFILE or credentials from the environment."
  type        = string
  default     = null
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

variable "github_user" {
  type    = string
  default = "nbryant"
}

variable "github_pages_challenge" {
  description = <<-EOT
    Value of the TXT record GitHub shows under Settings > Pages > Add a verified domain.
    Not secret (it's public in DNS). The record is created only once this is set.
  EOT
  type        = string
  default     = ""
}

variable "ttl" {
  type    = number
  default = 3600
}
