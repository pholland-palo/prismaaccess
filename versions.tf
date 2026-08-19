terraform {
  required_version = ">= 1.5.0"

  required_providers {
    scm = {
      source = "paloaltonetworks/scm"
      # Intentionally unpinned for the first `terraform init`. Once that
      # resolves a version, copy it here (e.g. version = "~> 0.4") and
      # commit the generated .terraform.lock.hcl so future runs are
      # reproducible.
    }
    null = {
      source  = "hashicorp/null"
      version = "~> 3.2"
    }
  }
}
