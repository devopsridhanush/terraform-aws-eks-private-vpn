variable "project_name" {
  description = "Project name used in resource names and tags."
  type        = string
  default     = "eks-private-vpn"
}

variable "environment" {
  description = "Environment name. Example: dev, qa, prod."
  type        = string
  default     = "dev"
}

variable "aws_region" {
  description = "AWS Region where resources will be created."
  type        = string
  default     = "us-east-1"
}

variable "aws_profile" {
  description = "Optional local AWS CLI profile name. Recommended instead of access keys in tfvars."
  type        = string
  default     = null
}

variable "aws_access_key" {
  description = "Optional AWS access key. Do not commit terraform.tfvars. Prefer aws_profile or environment variables."
  type        = string
  default     = null
  sensitive   = true
}

variable "aws_secret_key" {
  description = "Optional AWS secret key. Do not commit terraform.tfvars. Prefer aws_profile or environment variables."
  type        = string
  default     = null
  sensitive   = true
}

variable "vpc_cidr" {
  description = "Dedicated VPC CIDR for this EKS cluster. Must not overlap with Client VPN CIDR."
  type        = string
  default     = "10.60.0.0/16"
}

variable "az_count" {
  description = "Number of Availability Zones to use. Minimum 2 is recommended for EKS."
  type        = number
  default     = 2

  validation {
    condition     = var.az_count >= 2
    error_message = "az_count should be at least 2 for a healthy EKS setup."
  }
}

variable "public_subnet_cidrs" {
  description = "Optional explicit public subnet CIDRs. Leave empty to auto-generate from vpc_cidr."
  type        = list(string)
  default     = []
}

variable "private_subnet_cidrs" {
  description = "Optional explicit private subnet CIDRs. Leave empty to auto-generate from vpc_cidr."
  type        = list(string)
  default     = []
}

variable "single_nat_gateway" {
  description = "Use one NAT Gateway to reduce sandbox cost. Set false for one NAT Gateway per AZ."
  type        = bool
  default     = true
}

variable "kubernetes_version" {
  description = "EKS Kubernetes version. Keep this on a currently supported AWS EKS version."
  type        = string
  default     = "1.33"
}

variable "cluster_endpoint_public_access" {
  description = "Whether to expose the EKS Kubernetes API endpoint publicly. Default false because Client VPN is used."
  type        = bool
  default     = false
}

variable "cluster_endpoint_public_access_cidrs" {
  description = "Public CIDRs allowed to access the EKS API if public endpoint is enabled."
  type        = list(string)
  default     = []
}

variable "eks_admin_principal_arns" {
  description = "Additional IAM user/role ARNs that should receive EKS cluster-admin access through EKS access entries. The Terraform caller also gets admin access."
  type        = list(string)
  default     = []
}

variable "eks_managed_node_groups" {
  description = "EKS managed node group configuration. Edit this when product workloads need larger/smaller nodes."
  type        = any
  default = {
    default = {
      ami_type       = "AL2023_x86_64_STANDARD"
      instance_types = ["t3.medium"]
      capacity_type  = "ON_DEMAND"
      min_size       = 1
      max_size       = 3
      desired_size   = 2
      disk_size      = 30
    }
  }
}

variable "client_vpn_client_cidr" {
  description = "CIDR range assigned to VPN clients. Must not overlap with VPC CIDR."
  type        = string
  default     = "172.16.0.0/22"
}

variable "client_vpn_split_tunnel" {
  description = "When true, only VPC/private routes go through the VPN."
  type        = bool
  default     = true
}

variable "client_vpn_dns_servers_override" {
  description = "Optional DNS servers for Client VPN. Defaults to VPC AmazonProvidedDNS address, vpc_cidr + 2."
  type        = list(string)
  default     = null
}

variable "client_vpn_enable_connection_logs" {
  description = "Enable CloudWatch logs for AWS Client VPN connections."
  type        = bool
  default     = true
}

variable "client_vpn_log_retention_days" {
  description = "CloudWatch retention for Client VPN connection logs."
  type        = number
  default     = 30
}

variable "client_vpn_generate_certificates" {
  description = "Generate self-signed CA/server/client certs for sandbox use. For production, set false and provide ACM ARNs."
  type        = bool
  default     = true
}

variable "client_vpn_server_certificate_arn" {
  description = "Existing ACM server certificate ARN for AWS Client VPN. Required when generate_certificates=false."
  type        = string
  default     = null
}

variable "client_vpn_root_certificate_chain_arn" {
  description = "Existing ACM client root certificate chain ARN for Client VPN mutual authentication. Required when generate_certificates=false."
  type        = string
  default     = null
}

variable "client_vpn_additional_route_cidrs" {
  description = "Additional private CIDR routes reachable through Client VPN, for future peering/TGW/on-prem routes. VPC CIDR route is handled by target network association."
  type        = list(string)
  default     = []
}

variable "cluster_security_group_additional_rules" {
  description = "Extra EKS cluster security group rules for future product requirements."
  type        = any
  default     = {}
}

variable "node_security_group_additional_rules" {
  description = "Extra EKS node security group rules for future product requirements."
  type        = any
  default     = {}
}

variable "tags" {
  description = "Additional tags applied to all supported resources."
  type        = map(string)
  default     = {}
}
