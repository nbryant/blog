# Runs without AWS credentials: the provider is mocked. `tofu test` from infra/dns.

mock_provider "aws" {
  mock_data "aws_route53_zone" {
    defaults = {
      zone_id      = "Z0000000000TEST"
      name_servers = ["ns-1.awsdns-00.com.", "ns-2.awsdns-00.net.", "ns-3.awsdns-00.org.", "ns-4.awsdns-00.co.uk."]
    }
  }
}

run "github_pages_records" {
  command = plan

  assert {
    condition     = toset(aws_route53_record.apex_a.records) == toset(["185.199.108.153", "185.199.109.153", "185.199.110.153", "185.199.111.153"])
    error_message = "Apex A records must be GitHub Pages' four IPv4 addresses."
  }

  assert {
    condition     = length(aws_route53_record.apex_aaaa.records) == 4
    error_message = "Apex AAAA must list GitHub Pages' four IPv6 addresses."
  }

  assert {
    condition     = aws_route53_record.www.records == toset(["nbryant.github.io"])
    error_message = "www must be a CNAME to nbryant.github.io."
  }

  assert {
    condition     = length(aws_route53_record.github_pages_challenge) == 0
    error_message = "No challenge TXT record until its value is set."
  }
}

run "challenge_record_when_set" {
  command = plan

  variables {
    github_pages_challenge = "abc123"
  }

  assert {
    condition     = aws_route53_record.github_pages_challenge[0].name == "_github-pages-challenge-nbryant.nathanbryant.com"
    error_message = "Challenge record name is wrong."
  }
}
