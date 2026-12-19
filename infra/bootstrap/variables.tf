variable "region" {
  type    = string
  default = "us-east-1"
}

variable "aws_profile" {
  description = "AWS CLI profile of the person applying this stack (an admin). Empty: use credentials from the environment (see ../README.md)."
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
  description = "The platform's shared state bucket; ../dns keeps its state under blog/dns/."
  type        = string
  default     = "nbryant-tfstate"
}

variable "role_name" {
  type    = string
  default = "blog-dns"
}

variable "trusted_principal_arns" {
  description = <<-EOT
    IAM principals allowed to assume the role. Empty means the account itself, so any
    user or role in it whose own policy allows sts:AssumeRole on this role (admins do;
    the claude-agent role does only when agent_assumable is set).
  EOT
  type        = list(string)
  default     = []
}

variable "agent_assumable" {
  description = "Let coding agents (the claude-agent role) plan and, with Nathan's OK, apply ../dns: tags the role and attaches the platform's agent-guardrails. On since 2026-12-19, at Nathan's request; false removes agent access."
  type        = bool
  default     = true
}
