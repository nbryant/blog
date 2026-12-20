output "name_servers" {
  description = "Set these four as custom nameservers at the registrar (GoDaddy, until the registration moves to Route 53)."
  value       = aws_route53_zone.site.name_servers
}

output "zone_id" {
  value = aws_route53_zone.site.zone_id
}

output "role_arn" {
  description = "Goes into the blog-dns profile in ~/.aws/config."
  value       = aws_iam_role.dns.arn
}

output "state_bucket" {
  value = var.state_bucket
}

output "aws_config_profile" {
  description = "Append to ~/.aws/config."
  value       = <<-EOT
    [profile blog-dns]
    role_arn = ${aws_iam_role.dns.arn}
    source_profile = ${var.agent_assumable ? "claude-agent" : (var.aws_profile == "" ? "admin" : var.aws_profile)}
    role_session_name = blog-dns
    region = ${var.region}
  EOT
}
