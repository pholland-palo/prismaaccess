output "tenant_folders" {
  description = "Top-level folder names visible in this tenant. A non-empty list confirms the service account authenticated and Terraform can reach the Strata Cloud Manager API."
  value       = [for f in data.scm_folder_list.tenant.data : f.name]
}
