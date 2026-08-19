# Manages Infrastructure Subnet / Infrastructure BGP AS (SCM GUI: Workflows
# > Prisma Access > Settings > Infrastructure Settings) via the raw SCM REST
# API (GET/PUT /shared-infrastructure-settings). The paloaltonetworks/scm
# Terraform provider has a resource for this endpoint in its source but does
# not register it in the compiled binary, so it can't be managed as a normal
# Terraform resource today - see README.md for details.
#
# This is a stopgap, not a real Terraform resource: it shells out to
# scripts/shared_infrastructure_settings.py via local-exec, so there's no
# native drift detection or plan-time diff - only "did var.infra_bgp_as /
# var.infra_subnet change since the last apply" (via triggers). The script
# itself is idempotent (it reads current values first and only PUTs if
# something actually differs), so re-running is always safe.
#
# Only runs at all if you set var.infra_bgp_as and/or var.infra_subnet -
# both default to null, which is a safe no-op (nothing is read or changed).
resource "null_resource" "shared_infrastructure_settings" {
  count = (var.infra_bgp_as != null || var.infra_subnet != null) ? 1 : 0

  triggers = {
    infra_bgp_as = coalesce(var.infra_bgp_as, "unchanged")
    infra_subnet = coalesce(var.infra_subnet, "unchanged")
  }

  provisioner "local-exec" {
    command = "python3 ${path.module}/scripts/shared_infrastructure_settings.py"

    environment = {
      SCM_AUTH_URL                 = var.scm_auth_url
      SCM_HOST                     = var.scm_host
      SCM_CLIENT_ID                = var.scm_client_id
      SCM_CLIENT_SECRET            = var.scm_client_secret
      SCM_TSG_ID                   = var.scm_tsg_id
      TARGET_INFRA_BGP_AS          = coalesce(var.infra_bgp_as, "")
      TARGET_INFRASTRUCTURE_SUBNET = coalesce(var.infra_subnet, "")
    }
  }
}
