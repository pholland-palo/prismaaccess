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
