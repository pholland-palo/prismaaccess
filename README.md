# Prisma Access — Terraform Foundation

Terraform configuration for a new Prisma Access tenant, managed through the
Strata Cloud Manager (SCM) API using the official
[`paloaltonetworks/scm`](https://registry.terraform.io/providers/PaloAltoNetworks/scm/latest)
provider. Prisma Access itself has no separate Terraform provider — all
configuration (remote networks, mobile users, service connections, security
policy, objects, etc.) goes through SCM.

This initial commit only sets up **authentication and a connectivity check**
(a read-only data source that lists your tenant's top-level folders). No
Prisma Access objects are created yet. Once you've confirmed `terraform plan`
authenticates successfully, we'll build out remote networks, mobile users,
and/or service connections on top of this.

## Prerequisites

- Terraform >= 1.5.0
- A Strata Cloud Manager tenant (this is your Prisma Access tenant)
- A service account with API access, and its **Client ID** / **Client
  Secret**
- Your tenant's **TSG ID** (Tenant Service Group ID)

### If you ever need to create a new service account

1. Log in to [Strata Cloud Manager](https://apps.paloaltonetworks.com).
2. Go to **Settings > Identity & Access > Service Accounts**.
3. Create a service account, assign it an appropriate role (start with a
   least-privilege custom role once you know which components you'll
   manage; use a built-in admin role for initial testing).
4. Save the Client ID and Client Secret immediately — the secret is only
   shown once.
5. Your TSG ID is visible in **Settings > Overview**, or alongside the
   service account details.

## Authentication

The provider needs `client_id`, `client_secret`, and a `scope` derived from
your TSG ID (`tsg_id:<your TSG ID>`). Supply these one of two ways:

**Option A — environment variables (recommended, keeps secrets out of any
file on disk):**

`providers.tf` wires the provider's auth arguments to Terraform variables
(`var.scm_client_id`, etc.), so Terraform's `TF_VAR_<name>` convention is
what populates them — not the `scm` provider's own `SCM_CLIENT_ID`-style
env vars, which only apply when a provider argument is left unset in the
provider block.

```bash
export TF_VAR_scm_client_id="your-client-id"
export TF_VAR_scm_client_secret="your-client-secret"
export TF_VAR_scm_tsg_id="your-tsg-id"
```

**Option B — a `terraform.tfvars` file:**

```bash
cp terraform.tfvars.example terraform.tfvars
# edit terraform.tfvars with real values
```

`terraform.tfvars` is git-ignored, but option A is preferred since it never
touches disk in a way that could be accidentally committed.

## Usage

```bash
terraform init
terraform plan
terraform apply
```

On success, `terraform plan`/`apply` will show the `tenant_folders` output —
a list of your tenant's default top-level folders (typically `Shared`,
`Mobile Users`, `Remote Networks`, `Service Connections`, and similar). A
populated list confirms the service account authenticated correctly. An
auth failure will surface as an error during `plan`, not as an empty list.

## Repository layout

| File | Purpose |
|---|---|
| `versions.tf` | Terraform and provider version requirements |
| `providers.tf` | `scm` provider configuration (reads auth from variables) |
| `variables.tf` | Input variables, incl. service account credentials and TSG ID |
| `foundation.tf` | Read-only auth/connectivity check |
| `outputs.tf` | Outputs for the connectivity check |
| `terraform.tfvars.example` | Template for local credential values |

## Next steps

Once auth is verified, we can layer on the pieces of Prisma Access you
actually need, for example:

- **Remote Networks** — `scm_remote_network`, `scm_ike_gateway`,
  `scm_ipsec_tunnel`, and related IKE/IPSec crypto profile resources, to
  bring branch/datacenter sites in over IPSec.
- **Mobile Users (GlobalProtect)** — portal/gateway configuration for
  remote user VPN.
- **Service Connections** — connections from Prisma Access into your
  cloud VPCs/VNets.
- **Security policy & objects** — `scm_security_rule`, `scm_address`,
  `scm_address_group`, `scm_application_group`, etc., typically organized
  under folders via `scm_folder`.

Tell me which of these you want next and I'll add it on top of this
foundation.
