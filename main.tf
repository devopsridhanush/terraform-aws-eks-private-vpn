data "aws_availability_zones" "available" {
  state = "available"
}

data "aws_caller_identity" "current" {}

module "vpc" {
  source = "./modules/vpc"

  name                 = local.name
  vpc_cidr             = var.vpc_cidr
  azs                  = local.azs
  public_subnet_cidrs  = local.public_subnet_cidrs
  private_subnet_cidrs = local.private_subnet_cidrs
  single_nat_gateway   = var.single_nat_gateway
  tags                 = local.common_tags
}

module "client_vpn" {
  source = "./modules/client-vpn"

  name                          = local.name
  vpc_id                        = module.vpc.vpc_id
  vpc_cidr                      = var.vpc_cidr
  subnet_ids                    = module.vpc.private_subnet_ids
  client_cidr_block             = var.client_vpn_client_cidr
  split_tunnel                  = var.client_vpn_split_tunnel
  dns_servers                   = var.client_vpn_dns_servers_override == null ? [local.vpc_dns_server_ip] : var.client_vpn_dns_servers_override
  enable_connection_logs        = var.client_vpn_enable_connection_logs
  cloudwatch_log_retention_days = var.client_vpn_log_retention_days
  generate_certificates         = var.client_vpn_generate_certificates
  server_certificate_arn        = var.client_vpn_server_certificate_arn
  root_certificate_chain_arn    = var.client_vpn_root_certificate_chain_arn
  additional_route_cidrs        = var.client_vpn_additional_route_cidrs
  tags                          = local.common_tags
}

module "eks" {
  source = "./modules/eks"

  cluster_name                            = local.name
  kubernetes_version                      = var.kubernetes_version
  vpc_id                                  = module.vpc.vpc_id
  private_subnet_ids                      = module.vpc.private_subnet_ids
  cluster_endpoint_public_access          = var.cluster_endpoint_public_access
  cluster_endpoint_public_access_cidrs    = var.cluster_endpoint_public_access_cidrs
  client_vpn_client_cidr                  = var.client_vpn_client_cidr
  eks_managed_node_groups                 = var.eks_managed_node_groups
  access_entries                          = local.eks_access_entries
  cluster_security_group_additional_rules = var.cluster_security_group_additional_rules
  node_security_group_additional_rules    = var.node_security_group_additional_rules
  tags                                    = local.common_tags
  client_vpn_source_cidrs                 = local.private_subnet_cidrs
}
