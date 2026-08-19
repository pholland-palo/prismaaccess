variable "scm_client_id" {
  description = "Client ID of the Strata Cloud Manager / Prisma Access service account used by Terraform."
  type        = string
}

variable "scm_client_secret" {
  description = "Client secret of the Strata Cloud Manager / Prisma Access service account used by Terraform."
  type        = string
  sensitive   = true
}

variable "scm_tsg_id" {
  description = "Tenant Service Group (TSG) ID of your Strata Cloud Manager tenant. Found in SCM under Settings > Overview, or in the service account's details."
  type        = string
}

variable "scm_host" {
  description = "Strata Cloud Manager API hostname."
  type        = string
  default     = "api.sase.paloaltonetworks.com"
}

variable "scm_auth_url" {
  description = "OAuth2 token endpoint used to exchange the service account's client credentials for an access token."
  type        = string
  default     = "https://auth.apps.paloaltonetworks.com/auth/v1/oauth2/access_token"
}

variable "infra_as_range_start" {
  description = "Start of the private BGP AS number range used internally by Prisma Access for its Auto-VPN mesh between nodes."
  type        = number
  default     = 65001
}

variable "infra_as_range_end" {
  description = "End of the private BGP AS number range used internally by Prisma Access for its Auto-VPN mesh between nodes."
  type        = number
  default     = 65534
}

variable "infra_vpn_address_pool" {
  description = "CIDR block(s) reserved for Prisma Access's internal infrastructure addressing. Must not overlap with any existing on-prem or cloud private address space."
  type        = list(string)
  default     = ["192.168.70.0/24"]
}

variable "infra_enable_mesh_between_hubs" {
  description = "Whether Prisma Access hub nodes (remote networks, service connections) mesh directly with each other."
  type        = bool
  default     = true
}
