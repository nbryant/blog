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
    condition     = aws_s3_bucket_public_access_block.state.restrict_public_buckets
    error_message = "State bucket must block public access."
  }
}
