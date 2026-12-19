# Long-lived pieces the DNS stack depends on, following the account's platform
# contract (PLATFORM.md in the private personal-infra repo):
# - the Route 53 hosted zone (its name servers go into the registrar once, so it
#   must outlive any rebuild of the records),
# - the blog-dns role, which can change records in this zone and read and write
#   ../dns state under blog/dns/ in the platform's shared state bucket, and
#   nothing else. Agents may assume it while agent_assumable is true (the default).

data "aws_caller_identity" "current" {}
data "aws_partition" "current" {}

locals {
  account    = data.aws_caller_identity.current.account_id
  partition  = data.aws_partition.current.partition
  state_keys = "blog/dns/*"
  state_arn  = "arn:${local.partition}:s3:::${var.state_bucket}"
  trusted    = length(var.trusted_principal_arns) > 0 ? var.trusted_principal_arns : ["arn:${local.partition}:iam::${local.account}:root"]
}

# --- hosted zone --------------------------------------------------------------

resource "aws_route53_zone" "site" {
  name    = var.domain
  comment = "nbryant/blog: records managed in infra/dns"

  lifecycle {
    prevent_destroy = true
  }
}

# --- role ----------------------------------------------------------------------

data "aws_iam_policy_document" "trust" {
  statement {
    sid     = "PeopleInThisAccount"
    actions = ["sts:AssumeRole", "sts:SetSourceIdentity"]
    principals {
      type        = "AWS"
      identifiers = local.trusted
    }
  }

  # To let GitHub Actions apply ../dns later (issue #11), uncomment this
  # statement. The account's GitHub OIDC provider belongs to the platform: use
  # data "aws_iam_openid_connect_provider" with its URL, never create one here.
  #
  # statement {
  #   sid     = "GitHubActionsMainBranch"
  #   actions = ["sts:AssumeRoleWithWebIdentity"]
  #   principals {
  #     type        = "Federated"
  #     identifiers = ["arn:${local.partition}:iam::${local.account}:oidc-provider/token.actions.githubusercontent.com"]
  #   }
  #   condition {
  #     test     = "StringEquals"
  #     variable = "token.actions.githubusercontent.com:aud"
  #     values   = ["sts.amazonaws.com"]
  #   }
  #   condition {
  #     test     = "StringEquals"
  #     variable = "token.actions.githubusercontent.com:sub"
  #     values   = ["repo:nbryant/blog:ref:refs/heads/main"]
  #   }
  # }
}

data "aws_iam_policy_document" "dns" {
  statement {
    sid = "RecordsInThisZone"
    actions = [
      "route53:GetHostedZone",
      "route53:ListResourceRecordSets",
      "route53:ChangeResourceRecordSets",
      "route53:ListTagsForResource",
    ]
    resources = [aws_route53_zone.site.arn]
  }

  statement {
    sid       = "WaitForChanges"
    actions   = ["route53:GetChange"]
    resources = ["arn:${local.partition}:route53:::change/*"]
  }

  # These calls can't be scoped to one zone. They only list zone names and counts.
  statement {
    sid = "FindTheZone"
    actions = [
      "route53:ListHostedZones",
      "route53:ListHostedZonesByName",
      "route53:GetHostedZoneCount",
    ]
    resources = ["*"]
  }

  statement {
    sid       = "ListStateKeys"
    actions   = ["s3:ListBucket"]
    resources = [local.state_arn]
    condition {
      test     = "StringLike"
      variable = "s3:prefix"
      values   = [local.state_keys]
    }
  }

  statement {
    sid       = "ReadWriteStateAndLock"
    actions   = ["s3:GetObject", "s3:PutObject", "s3:DeleteObject"]
    resources = ["${local.state_arn}/${local.state_keys}"]
  }
}

resource "aws_iam_role" "dns" {
  name                 = var.role_name
  path                 = "/blog/"
  description          = "Manages nbryant/blog DNS records and their OpenTofu state"
  assume_role_policy   = data.aws_iam_policy_document.trust.json
  max_session_duration = 3600
  tags                 = var.agent_assumable ? { "agent-assumable" = "true" } : {}
}

resource "aws_iam_role_policy" "dns" {
  name   = "blog-dns"
  role   = aws_iam_role.dns.id
  policy = data.aws_iam_policy_document.dns.json
}

# Platform contract: every agent-assumable role carries agent-guardrails. Its ARN
# is written as a literal (PLATFORM.md allows a literal or a data source) because
# the view-only claude-agent role can't call iam:GetPolicy, and it must be able to
# plan this stack.
resource "aws_iam_role_policy_attachment" "guardrails" {
  count      = var.agent_assumable ? 1 : 0
  role       = aws_iam_role.dns.name
  policy_arn = "arn:${local.partition}:iam::${local.account}:policy/guardrails/agent-guardrails"
}
