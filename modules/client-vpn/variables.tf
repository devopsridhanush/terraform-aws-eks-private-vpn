variable "name" {
  description = "Name prefix."
  type        = string
}

variable "vpc_id" {
  description = "VPC ID."
  type        = string
}

variable "vpc_cidr" {
  description = "VPC CIDR authorized through Client VPN."
  type        = string
}

variable "subnet_ids" {
  description = "Subnet IDs to associate with the Client VPN endpoint. Usually private subnets."
  type        = list(string)
}

variable "client_cidr_block" {
  description = "CIDR range assigned to VPN clients."
  type        = string
}

variable "split_tunnel" {
  description = "Whether split tunnel is enabled."
  type        = bool
}

variable "dns_servers" {
  description = "DNS servers pushed to VPN clients."
  type        = list(string)
}

variable "enable_connection_logs" {
  description = "Enable Client VPN connection logs."
  type        = bool
}

variable "cloudwatch_log_retention_days" {
  description = "Client VPN CloudWatch log retention days."
  type        = number
}

variable "generate_certificates" {
  description = "Generate dev/sandbox certs with Terraform."
  type        = bool
}

variable "server_certificate_arn" {
  description = "Existing ACM server certificate ARN."
  type        = string
  default     = null
}

variable "root_certificate_chain_arn" {
  description = "Existing ACM root certificate chain ARN for client auth."
  type        = string
  default     = null
}

variable "additional_route_cidrs" {
  description = "Additional CIDRs routed through Client VPN."
  type        = list(string)
  default     = []
}

variable "tags" {
  description = "Tags."
  type        = map(string)
  default     = {}
}
