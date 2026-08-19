# Prisma Access Infrastructure Settings (SCM: Workflows > Prisma Access >
# Settings > Infrastructure Settings). This is a tenant-wide singleton -
# only one instance can ever exist. If your tenant already has one
# (some tenants are provisioned with defaults), `terraform apply` will fail
# with an "already exists" style error; in that case import it first:
#
#   terraform import scm_auto_vpn_setting.infra singleton
#
# then re-run `terraform plan` to reconcile against these values.
resource "scm_auto_vpn_setting" "infra" {
  enable_mesh_between_hubs = var.infra_enable_mesh_between_hubs
  vpn_address_pool         = var.infra_vpn_address_pool

  as_range = {
    start = var.infra_as_range_start
    end   = var.infra_as_range_end
  }
}
