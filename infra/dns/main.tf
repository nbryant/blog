# Records that point the domain at GitHub Pages.
# https://docs.github.com/en/pages/configuring-a-custom-domain-for-your-github-pages-site/managing-a-custom-domain-for-your-github-pages-site

data "aws_route53_zone" "site" {
  name = var.domain
}

locals {
  pages_ipv4 = ["185.199.108.153", "185.199.109.153", "185.199.110.153", "185.199.111.153"]
  pages_ipv6 = ["2606:50c0:8000::153", "2606:50c0:8001::153", "2606:50c0:8002::153", "2606:50c0:8003::153"]
}

resource "aws_route53_record" "apex_a" {
  zone_id = data.aws_route53_zone.site.zone_id
  name    = var.domain
  type    = "A"
  ttl     = var.ttl
  records = local.pages_ipv4
}

resource "aws_route53_record" "apex_aaaa" {
  zone_id = data.aws_route53_zone.site.zone_id
  name    = var.domain
  type    = "AAAA"
  ttl     = var.ttl
  records = local.pages_ipv6
}

# GitHub redirects www to the apex once the custom domain is set in Pages.
resource "aws_route53_record" "www" {
  zone_id = data.aws_route53_zone.site.zone_id
  name    = "www.${var.domain}"
  type    = "CNAME"
  ttl     = var.ttl
  records = ["${var.github_user}.github.io"]
}

# Only Let's Encrypt, which GitHub Pages uses, may issue certificates for the domain.
# Add "amazon.com" here if you ever put an ACM certificate (CloudFront) in front.
resource "aws_route53_record" "caa" {
  zone_id = data.aws_route53_zone.site.zone_id
  name    = var.domain
  type    = "CAA"
  ttl     = var.ttl
  records = ["0 issue \"letsencrypt.org\""]
}

# Proves to GitHub that this account owns the domain, so no one else can point it
# at their own Pages site. Keep it after verification.
resource "aws_route53_record" "github_pages_challenge" {
  count   = var.github_pages_challenge == "" ? 0 : 1
  zone_id = data.aws_route53_zone.site.zone_id
  name    = "_github-pages-challenge-${var.github_user}.${var.domain}"
  type    = "TXT"
  ttl     = 300
  records = [var.github_pages_challenge]
}
