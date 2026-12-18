output "name_servers" {
  description = "The zone's name servers: these go into Spaceship as custom nameservers."
  value       = data.aws_route53_zone.site.name_servers
}

output "check" {
  description = "Commands to confirm the records resolve publicly."
  value       = <<-EOT
    dig +short ${var.domain} A
    dig +short ${var.domain} AAAA
    dig +short www.${var.domain}
    dig +short ${var.domain} CAA
    dig +short TXT _github-pages-challenge-${var.github_user}.${var.domain}
  EOT
}
