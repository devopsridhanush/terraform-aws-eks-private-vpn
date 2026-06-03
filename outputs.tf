output "aws_account_id" {
  description = "AWS account where this stack was deployed."
  value       = data.aws_caller_identity.current.account_id
}

output "vpc_id" {
  description = "Dedicated EKS VPC ID."
  value       = module.vpc.vpc_id
}

output "public_subnet_ids" {
  description = "Public subnet IDs used for NAT/load balancers."
  value       = module.vpc.public_subnet_ids
}

output "private_subnet_ids" {
  description = "Private subnet IDs used for EKS control plane, nodes, and Client VPN association."
  value       = module.vpc.private_subnet_ids
}

output "cluster_name" {
  description = "EKS cluster name."
  value       = module.eks.cluster_name
}

output "cluster_endpoint" {
  description = "EKS Kubernetes API endpoint. Private endpoint by default."
  value       = module.eks.cluster_endpoint
}

output "cluster_security_group_id" {
  description = "EKS cluster security group ID."
  value       = module.eks.cluster_security_group_id
}

output "node_security_group_id" {
  description = "EKS node security group ID."
  value       = module.eks.node_security_group_id
}

output "client_vpn_endpoint_id" {
  description = "AWS Client VPN endpoint ID."
  value       = module.client_vpn.client_vpn_endpoint_id
}

output "client_vpn_security_group_id" {
  description = "AWS Client VPN security group ID."
  value       = module.client_vpn.security_group_id
}

output "kubeconfig_command" {
  description = "Run this after connecting to Client VPN to update kubeconfig."
  value       = "aws eks update-kubeconfig --region ${var.aws_region} --name ${module.eks.cluster_name}"
}

output "vpn_config_command" {
  description = "Run this after terraform apply to generate a local .ovpn file with embedded client cert and key."
  value       = "./scripts/render-client-vpn-config.sh ${var.aws_region} ${module.client_vpn.client_vpn_endpoint_id}"
}
