variable "cluster_name" {
  description = "EKS cluster name."
  type        = string
}

variable "kubernetes_version" {
  description = "EKS Kubernetes version."
  type        = string
}

variable "vpc_id" {
  description = "VPC ID."
  type        = string
}

variable "client_vpn_source_cidrs" {
  description = "CIDRs seen by EKS after AWS Client VPN SNAT. Usually the private subnet CIDRs used by Client VPN associations."
  type        = list(string)
}

variable "private_subnet_ids" {
  description = "Private subnet IDs for EKS."
  type        = list(string)
}

variable "cluster_endpoint_public_access" {
  description = "Enable public EKS API endpoint."
  type        = bool
}

variable "cluster_endpoint_public_access_cidrs" {
  description = "CIDRs allowed to use public EKS API endpoint."
  type        = list(string)
}

variable "client_vpn_client_cidr" {
  description = "Client VPN CIDR allowed to reach EKS API and nodes."
  type        = string
}

variable "eks_managed_node_groups" {
  description = "Managed node group configuration."
  type        = any
}

variable "access_entries" {
  description = "EKS access entries."
  type        = any
  default     = {}
}

variable "cluster_security_group_additional_rules" {
  description = "Extra cluster SG rules."
  type        = any
  default     = {}
}

variable "node_security_group_additional_rules" {
  description = "Extra node SG rules."
  type        = any
  default     = {}
}

variable "tags" {
  description = "Tags."
  type        = map(string)
  default     = {}
}
