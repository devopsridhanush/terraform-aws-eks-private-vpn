locals {
  default_cluster_security_group_rules = {
    vpn_to_eks_api = {
      description = "Allow AWS Client VPN clients to reach private EKS Kubernetes API"
      protocol    = "tcp"
      from_port   = 443
      to_port     = 443
      type        = "ingress"
      cidr_blocks = var.client_vpn_source_cidrs
    }
  }

  default_node_security_group_rules = {
    vpn_to_nodes = {
      description = "Allow VPN clients to reach node/pod ports for private testing and internal services"
      protocol    = "all"
      from_port   = 0
      to_port     = 0
      type        = "ingress"
      cidr_blocks = var.client_vpn_source_cidrs
    }
  }
}

module "eks" {
  source  = "terraform-aws-modules/eks/aws"
  version = "~> 21.0"

  name               = var.cluster_name
  kubernetes_version = var.kubernetes_version

  endpoint_private_access      = true
  endpoint_public_access       = var.cluster_endpoint_public_access
  endpoint_public_access_cidrs = var.cluster_endpoint_public_access ? var.cluster_endpoint_public_access_cidrs : []

  authentication_mode                      = "API_AND_CONFIG_MAP"
  enable_cluster_creator_admin_permissions = true

  vpc_id                   = var.vpc_id
  subnet_ids               = var.private_subnet_ids
  control_plane_subnet_ids = var.private_subnet_ids

  addons = {
    vpc-cni = {
      before_compute = true
      most_recent    = true
    }
    coredns = {
      most_recent = true
    }
    kube-proxy = {
      most_recent = true
    }
    eks-pod-identity-agent = {
      before_compute = true
      most_recent    = true
    }
  }

  eks_managed_node_groups = var.eks_managed_node_groups

  security_group_additional_rules      = merge(local.default_cluster_security_group_rules, var.cluster_security_group_additional_rules)
  node_security_group_additional_rules = merge(local.default_node_security_group_rules, var.node_security_group_additional_rules)

  access_entries = var.access_entries

  tags = var.tags
}
