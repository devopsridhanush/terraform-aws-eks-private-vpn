locals {
  generated_server_certificate_arn = var.generate_certificates ? aws_acm_certificate.server[0].arn : null

  effective_server_certificate_arn = var.generate_certificates ? local.generated_server_certificate_arn : var.server_certificate_arn

  # When server and client certs are issued by the same CA, AWS allows using the server ACM ARN for both fields.
  effective_root_certificate_chain_arn = var.generate_certificates ? local.generated_server_certificate_arn : var.root_certificate_chain_arn

  additional_routes = {
    for route in flatten([
      for subnet_index, subnet_id in var.subnet_ids : [
        for cidr_index, cidr in var.additional_route_cidrs : {
          key       = "${subnet_index}-${cidr_index}"
          subnet_id = subnet_id
          cidr      = cidr
        }
      ]
    ]) : route.key => route
  }
}

################################################################################
# Development certificates for AWS Client VPN mutual authentication
# For production, use your enterprise PKI / ACM certs instead.
################################################################################

resource "tls_private_key" "ca" {
  count     = var.generate_certificates ? 1 : 0
  algorithm = "RSA"
  rsa_bits  = 2048
}

resource "tls_self_signed_cert" "ca" {
  count           = var.generate_certificates ? 1 : 0
  private_key_pem = tls_private_key.ca[0].private_key_pem

  subject {
    common_name  = "${var.name}-client-vpn-ca"
    organization = "sandbox"
  }

  is_ca_certificate     = true
  validity_period_hours = 87600

  allowed_uses = [
    "cert_signing",
    "crl_signing",
    "digital_signature"
  ]
}

resource "tls_private_key" "server" {
  count     = var.generate_certificates ? 1 : 0
  algorithm = "RSA"
  rsa_bits  = 2048
}

resource "tls_cert_request" "server" {
  count           = var.generate_certificates ? 1 : 0
  private_key_pem = tls_private_key.server[0].private_key_pem

  dns_names = ["server"]

  subject {
    common_name  = "server"
    organization = "sandbox"
  }
}

resource "tls_locally_signed_cert" "server" {
  count              = var.generate_certificates ? 1 : 0
  cert_request_pem   = tls_cert_request.server[0].cert_request_pem
  ca_private_key_pem = tls_private_key.ca[0].private_key_pem
  ca_cert_pem        = tls_self_signed_cert.ca[0].cert_pem

  validity_period_hours = 8760

  allowed_uses = [
    "digital_signature",
    "key_encipherment",
    "server_auth"
  ]
}

resource "tls_private_key" "client" {
  count     = var.generate_certificates ? 1 : 0
  algorithm = "RSA"
  rsa_bits  = 2048
}

resource "tls_cert_request" "client" {
  count           = var.generate_certificates ? 1 : 0
  private_key_pem = tls_private_key.client[0].private_key_pem

  subject {
    common_name  = "client1.${var.name}.local"
    organization = "sandbox"
  }
}

resource "tls_locally_signed_cert" "client" {
  count              = var.generate_certificates ? 1 : 0
  cert_request_pem   = tls_cert_request.client[0].cert_request_pem
  ca_private_key_pem = tls_private_key.ca[0].private_key_pem
  ca_cert_pem        = tls_self_signed_cert.ca[0].cert_pem

  validity_period_hours = 8760

  allowed_uses = [
    "digital_signature",
    "key_encipherment",
    "client_auth"
  ]
}

resource "aws_acm_certificate" "server" {
  count = var.generate_certificates ? 1 : 0

  private_key       = tls_private_key.server[0].private_key_pem
  certificate_body  = tls_locally_signed_cert.server[0].cert_pem
  certificate_chain = tls_self_signed_cert.ca[0].cert_pem

  tags = merge(var.tags, {
    Name = "${var.name}-client-vpn-server"
  })

  lifecycle {
    create_before_destroy = true
  }
}

resource "local_sensitive_file" "client_certificate" {
  count           = var.generate_certificates ? 1 : 0
  filename        = "${path.root}/.client-vpn-client.crt"
  content         = tls_locally_signed_cert.client[0].cert_pem
  file_permission = "0600"
}

resource "local_sensitive_file" "client_private_key" {
  count           = var.generate_certificates ? 1 : 0
  filename        = "${path.root}/.client-vpn-client.key"
  content         = tls_private_key.client[0].private_key_pem
  file_permission = "0600"
}

resource "local_sensitive_file" "ca_certificate" {
  count           = var.generate_certificates ? 1 : 0
  filename        = "${path.root}/.client-vpn-ca.crt"
  content         = tls_self_signed_cert.ca[0].cert_pem
  file_permission = "0600"
}

################################################################################
# AWS Client VPN
################################################################################

resource "aws_security_group" "client_vpn" {
  name        = "${var.name}-client-vpn-sg"
  description = "Security group attached to AWS Client VPN target network associations"
  vpc_id      = var.vpc_id

  egress {
    description = "Allow VPN endpoint egress to VPC/private resources"
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = [var.vpc_cidr]
  }

  tags = merge(var.tags, {
    Name = "${var.name}-client-vpn-sg"
  })
}

resource "aws_cloudwatch_log_group" "client_vpn" {
  count             = var.enable_connection_logs ? 1 : 0
  name              = "/aws/client-vpn/${var.name}"
  retention_in_days = var.cloudwatch_log_retention_days

  tags = var.tags
}

resource "aws_cloudwatch_log_stream" "client_vpn" {
  count          = var.enable_connection_logs ? 1 : 0
  name           = "connection-log"
  log_group_name = aws_cloudwatch_log_group.client_vpn[0].name
}

resource "aws_ec2_client_vpn_endpoint" "this" {
  description            = "${var.name} private EKS access VPN"
  server_certificate_arn = local.effective_server_certificate_arn
  client_cidr_block      = var.client_cidr_block
  vpc_id                 = var.vpc_id
  security_group_ids     = [aws_security_group.client_vpn.id]
  split_tunnel           = var.split_tunnel
  transport_protocol     = "udp"
  vpn_port               = 443
  dns_servers            = var.dns_servers
  self_service_portal    = "disabled"
  session_timeout_hours  = 8

  authentication_options {
    type                       = "certificate-authentication"
    root_certificate_chain_arn = local.effective_root_certificate_chain_arn
  }

  connection_log_options {
    enabled               = var.enable_connection_logs
    cloudwatch_log_group  = var.enable_connection_logs ? aws_cloudwatch_log_group.client_vpn[0].name : null
    cloudwatch_log_stream = var.enable_connection_logs ? aws_cloudwatch_log_stream.client_vpn[0].name : null
  }

  tags = merge(var.tags, {
    Name = "${var.name}-client-vpn"
  })

  lifecycle {
    precondition {
      condition     = var.generate_certificates || (var.server_certificate_arn != null && var.root_certificate_chain_arn != null)
      error_message = "When generate_certificates=false, provide both server_certificate_arn and root_certificate_chain_arn."
    }
  }
}

resource "aws_ec2_client_vpn_network_association" "this" {
  for_each = {
    for subnet_index, subnet_id in var.subnet_ids : subnet_index => subnet_id
  }

  client_vpn_endpoint_id = aws_ec2_client_vpn_endpoint.this.id
  subnet_id              = each.value
}

resource "aws_ec2_client_vpn_authorization_rule" "vpc" {
  client_vpn_endpoint_id = aws_ec2_client_vpn_endpoint.this.id
  target_network_cidr    = var.vpc_cidr
  authorize_all_groups   = true
  description            = "Authorize VPN clients to access VPC CIDR"

  depends_on = [aws_ec2_client_vpn_network_association.this]
}

resource "aws_ec2_client_vpn_route" "additional" {
  for_each = local.additional_routes

  client_vpn_endpoint_id = aws_ec2_client_vpn_endpoint.this.id
  destination_cidr_block = each.value.cidr
  target_vpc_subnet_id   = each.value.subnet_id
  description            = "Additional VPN route to ${each.value.cidr}"

  depends_on = [aws_ec2_client_vpn_network_association.this]
}

resource "aws_ec2_client_vpn_authorization_rule" "additional" {
  for_each = toset(var.additional_route_cidrs)

  client_vpn_endpoint_id = aws_ec2_client_vpn_endpoint.this.id
  target_network_cidr    = each.value
  authorize_all_groups   = true
  description            = "Authorize VPN clients to access ${each.value}"

  depends_on = [aws_ec2_client_vpn_network_association.this]
}
