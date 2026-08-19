output "tenant_folders" {
  description = "Top-level folder names visible in this tenant. A non-empty list confirms the service account authenticated and Terraform can reach the Strata Cloud Manager API."
  value       = [for f in data.scm_folder_list.tenant.data : f.name]
}

output "infra_as_range" {
  description = "Configured Prisma Access infrastructure BGP AS range."
  value       = scm_auto_vpn_setting.infra.as_range
}

output "infra_vpn_address_pool" {
  description = "Configured Prisma Access infrastructure address pool."
  value       = scm_auto_vpn_setting.infra.vpn_address_pool
}
