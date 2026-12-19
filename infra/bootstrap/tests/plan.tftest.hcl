# Runs without AWS credentials: the provider is mocked. `tofu test` from infra/bootstrap.

mock_provider "aws" {
  mock_data "aws_caller_identity" {
    defaults = { account_id = "111111111111" }
  }
  mock_data "aws_partition" {
    defaults = { partition = "aws" }
  }
  mock_data "aws_iam_policy_document" {
    defaults = { json = "{\"Version\":\"2012-10-17\",\"Statement\":[]}" }
  }
}

run "plans_cleanly" {
  command = plan

  assert {
    condition     = aws_route53_zone.site.name == "nathanbryant.com"
    error_message = "Zone must be for the blog's domain."
  }

  assert {
    condition     = aws_iam_role.dns.name == "blog-dns" && aws_iam_role.dns.path == "/blog/"
    error_message = "Role name or path changed; the README and ~/.aws/config profile depend on them."
  }

  assert {
    condition     = aws_iam_role.dns.tags["agent-assumable"] == "true" && length(aws_iam_role_policy_attachment.guardrails) == 1
    error_message = "By default blog-dns is agent-assumable, and an agent-assumable role must carry the tag and the guardrails policy."
  }

  assert {
    condition     = aws_iam_role_policy_attachment.guardrails[0].policy_arn == "arn:aws:iam::111111111111:policy/guardrails/agent-guardrails"
    error_message = "Guardrails must be the platform's agent-guardrails policy."
  }
}

run "agent_access_off" {
  command = plan

  variables {
    agent_assumable = false
  }

  assert {
    condition     = length(aws_iam_role_policy_attachment.guardrails) == 0 && length(aws_iam_role.dns.tags) == 0
    error_message = "With agent_assumable = false, agents must not be able to assume blog-dns."
  }
}
