# Prisma Access — Terraform Foundation

Terraform configuration for a new Prisma Access tenant, managed through the
Strata Cloud Manager (SCM) API using the official
[`paloaltonetworks/scm`](https://registry.terraform.io/providers/PaloAltoNetworks/scm/latest)
provider. Prisma Access itself has no separate Terraform provider — all
configuration (remote networks, mobile users, service connections, security
policy, objects, etc.) goes through SCM.

So far this configures:

- **Authentication + connectivity check** — a read-only data source that
  lists your tenant's top-level folders, confirming auth works.

Remote networks, mobile users, and service connections come next.

### Infrastructure Settings (Infrastructure Subnet / Infrastructure BGP AS)

SCM's *Workflows > Prisma Access > Settings > Infrastructure Settings* page
(the tenant-wide **Infrastructure Subnet** and **Infrastructure BGP AS**
values, default AS `65534`) has **no working resource in the
`paloaltonetworks/scm` Terraform provider** — it exists in the provider's
source (`scm_shared_infrastructure_setting`) but is commented out and not
registered in the compiled binary (confirmed by inspecting
`internal/provider/deployment_services/resources.go` in the provider's
GitHub repo).

The underlying REST API endpoint (`GET`/`PUT /shared-infrastructure-settings`)
*does* exist and is fully documented in PANW's own OpenAPI spec
(`PaloAltoNetworks/scm-go`), so `shared_infrastructure_settings.tf` manages
it directly via that raw API instead of waiting on the provider. This is a
deliberate stopgap, not a real Terraform resource:

- It shells out to `scripts/shared_infrastructure_settings.py` via a
  `null_resource` + `local-exec` provisioner — no native drift detection,
  only "did `var.infra_bgp_as` / `var.infra_subnet` change since the last
  apply" (via `triggers`).
- The script itself is idempotent: it reads current settings first and only
  issues a `PUT` if something actually differs, so re-running is always
  safe.
- Both variables default to `null`, which is a safe no-op — nothing is
  read or changed until you set one. To manage this setting, set
  `TF_VAR_infra_bgp_as` / `TF_VAR_infra_subnet` (or the equivalent in
  `terraform.tfvars`) to your desired values.
- Requires `python3` on the machine running `terraform apply` (stdlib only,
  no extra packages needed).

If you'd rather not touch this via a workaround, it's still fine to just
set it manually in the GUI — it's a one-time tenant setup value either way.

(An earlier version of this repo mistakenly used `scm_auto_vpn_setting` for
this, which is actually a *different*, legitimate feature — Auto-VPN mesh
settings between hub nodes — not Infrastructure Settings. That resource has
been removed here since it wasn't what was intended. Note for the record:
because it's a singleton, that resource's `Delete` doesn't call the API at
all — it just drops the value from Terraform state. If you applied it
earlier, its AS range (65001–65534) and address pool (192.168.70.0/24) are
still live on your tenant's Auto-VPN settings and need to be reset manually
in the GUI if you don't want them.)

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
a list of your tenant's default top-level folders (typically `Mobile Users`,
`Remote Networks`, `Service Connections`, `Prisma Access`, and similar). A
populated list confirms the service account authenticated correctly. An
auth failure will surface as an error during `plan`, not as an empty list.

If you previously applied the `scm_auto_vpn_setting.infra` resource from an
earlier version of this repo, this `apply` will show it being destroyed —
that only removes it from Terraform's state (see the note above); it does
not revert anything on your tenant.

## Repository layout

| File | Purpose |
|---|---|
| `versions.tf` | Terraform and provider version requirements |
| `providers.tf` | `scm` provider configuration (reads auth from variables) |
| `variables.tf` | Input variables, incl. service account credentials and TSG ID |
| `foundation.tf` | Read-only auth/connectivity check |
| `shared_infrastructure_settings.tf` | Infrastructure Subnet / BGP AS via raw API (see above) |
| `scripts/shared_infrastructure_settings.py` | The raw API GET/PUT wrapper it calls |
| `outputs.tf` | Outputs for the connectivity check |
| `terraform.tfvars.example` | Template for local credential values |

## Next steps

Once the Infrastructure Settings page is set manually and auth is verified,
we can layer on the rest of Prisma Access as needed:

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
