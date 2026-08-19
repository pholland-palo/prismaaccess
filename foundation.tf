# Read-only check that Terraform can authenticate to your tenant. It lists
# the top-level folders Strata Cloud Manager provisions by default (Shared,
# Mobile Users, Remote Networks, Service Connections, etc.) without creating
# or changing anything.
data "scm_folder_list" "tenant" {}
