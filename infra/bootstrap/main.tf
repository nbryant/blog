# Long-lived pieces the DNS stack depends on:
# - the Route 53 hosted zone (its name servers go into the registrar once, so it
#   must outlive any rebuild of the records),
# - the S3 bucket holding ../dns state,
# - the blog-dns role, which can change records in this zone and read and write
#   that state, and nothing else.

data "aws_caller_identity" "current" {}
data "aws_partition" "current" {}

locals {
  account    = data.aws_caller_identity.current.account_id
  partition  = data.aws_partition.current.partition
  state_keys = "dns/*"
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

# --- state bucket --------------------------------------------------------------

resource "aws_s3_bucket" "state" {
  bucket = var.state_bucket

  lifecycle {
    prevent_destroy = true
  }
}

resource "aws_s3_bucket_versioning" "state" {
  bucket = aws_s3_bucket.state.id
  versioning_configuration {
    status = "Enabled"
  }
}

resource "aws_s3_bucket_server_side_encryption_configuration" "state" {
  bucket = aws_s3_bucket.state.id
  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm = "AES256"
    }
  }
}

resource "aws_s3_bucket_public_access_block" "state" {
  bucket                  = aws_s3_bucket.state.id
  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

resource "aws_s3_bucket_ownership_controls" "state" {
  bucket = aws_s3_bucket.state.id
  rule {
    object_ownership = "BucketOwnerEnforced"
  }
}

resource "aws_s3_bucket_lifecycle_configuration" "state" {
  bucket = aws_s3_bucket.state.id
  rule {
    id     = "expire-old-state-versions"
    status = "Enabled"
    filter {}
    noncurrent_version_expiration {
      noncurrent_days           = 90
      newer_noncurrent_versions = 10
    }
  }
}

data "aws_iam_policy_document" "state_tls_only" {
  statement {
    sid     = "DenyInsecureTransport"
    effect  = "Deny"
    actions = ["s3:*"]
    resources = [
      aws_s3_bucket.state.arn,
      "${aws_s3_bucket.state.arn}/*",
    ]
    principals {
      type        = "*"
      identifiers = ["*"]
    }
    condition {
      test     = "Bool"
      variable = "aws:SecureTransport"
      values   = ["false"]
    }
  }
}

resource "aws_s3_bucket_policy" "state" {
  bucket     = aws_s3_bucket.state.id
  policy     = data.aws_iam_policy_document.state_tls_only.json
  depends_on = [aws_s3_bucket_public_access_block.state]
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

  # To let GitHub Actions apply ../dns later (issue: "GitHub OIDC role for CI"),
  # uncomment this statement. It needs the account's GitHub OIDC provider
  # (token.actions.githubusercontent.com); create it here with
  # aws_iam_openid_connect_provider if the account doesn't have one yet.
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
    resources = [aws_s3_bucket.state.arn]
    condition {
      test     = "StringLike"
      variable = "s3:prefix"
      values   = [local.state_keys]
    }
  }

  statement {
    sid       = "ReadWriteStateAndLock"
    actions   = ["s3:GetObject", "s3:PutObject", "s3:DeleteObject"]
    resources = ["${aws_s3_bucket.state.arn}/${local.state_keys}"]
  }
}

resource "aws_iam_role" "dns" {
  name                 = var.role_name
  path                 = "/blog/"
  description          = "Manages nbryant/blog DNS records and their OpenTofu state"
  assume_role_policy   = data.aws_iam_policy_document.trust.json
  max_session_duration = 3600
}

resource "aws_iam_role_policy" "dns" {
  name   = "blog-dns"
  role   = aws_iam_role.dns.id
  policy = data.aws_iam_policy_document.dns.json
}
