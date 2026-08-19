provider "scm" {
  host          = var.scm_host
  auth_url      = var.scm_auth_url
  client_id     = var.scm_client_id
  client_secret = var.scm_client_secret
  scope         = "tsg_id:${var.scm_tsg_id}"
}
