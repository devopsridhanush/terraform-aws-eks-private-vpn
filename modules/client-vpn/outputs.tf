output "client_vpn_endpoint_id" {
  value = aws_ec2_client_vpn_endpoint.this.id
}

output "security_group_id" {
  value = aws_security_group.client_vpn.id
}

output "server_certificate_arn" {
  value = local.effective_server_certificate_arn
}

output "root_certificate_chain_arn" {
  value = local.effective_root_certificate_chain_arn
}

output "client_certificate_file" {
  value       = var.generate_certificates ? local_sensitive_file.client_certificate[0].filename : null
  description = "Generated client certificate file path when generate_certificates=true."
}

output "client_private_key_file" {
  value       = var.generate_certificates ? local_sensitive_file.client_private_key[0].filename : null
  description = "Generated client private key file path when generate_certificates=true."
  sensitive   = true
}
