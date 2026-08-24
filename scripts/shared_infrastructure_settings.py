#!/usr/bin/env python3
"""Read/update SCM Shared Infrastructure Settings via the raw REST API.

Wraps GET/PUT https://<host>/sse/config/v1/shared-infrastructure-settings
(Infrastructure Subnet / Infrastructure BGP AS in the SCM GUI). This exists
because the official paloaltonetworks/scm Terraform provider ships a
resource for this endpoint in source but does not register it in the
compiled binary, so it isn't usable via `terraform apply` directly. See
README.md for the full explanation.

Auth and request shape (OAuth2 client credentials + Basic auth for the
token exchange, Bearer token after) are reverse-engineered from the
provider's own client code (scm-go's client.go), not guessed.

Idempotent: reads the current settings first and only issues a PUT if the
requested values actually differ, so re-running is always safe. The PUT is
a full-object replace, but GET and PUT don't reliably agree on shape for
every field on this API, so only a known-safe allowlist of fields is
passed through from GET rather than the whole response - see the comment
in main() for which fields are excluded and why.

Invoked by Terraform via a local-exec provisioner (see
shared_infrastructure_settings.tf); all inputs arrive as environment
variables set there.
"""

import base64
import json
import os
import sys
import urllib.error
import urllib.parse
import urllib.request

REQUIRED_ENV = ["SCM_AUTH_URL", "SCM_HOST", "SCM_CLIENT_ID", "SCM_CLIENT_SECRET", "SCM_TSG_ID"]


def env(name, default=""):
    return os.environ.get(name, default)


def fail(message):
    sys.stderr.write(f"ERROR: {message}\n")
    sys.exit(1)


def redact(obj):
    """Copy of obj with api_key masked, for safe printing into apply logs."""
    copy = dict(obj)
    if copy.get("api_key"):
        copy["api_key"] = "***redacted***"
    return copy


def http_json(method, url, headers, body=None):
    data = json.dumps(body).encode() if body is not None else None
    req = urllib.request.Request(url, data=data, method=method)
    for k, v in headers.items():
        req.add_header(k, v)
    try:
        with urllib.request.urlopen(req) as resp:
            raw = resp.read()
            return json.loads(raw) if raw else {}
    except urllib.error.HTTPError as e:
        detail = e.read().decode(errors="replace")
        fail(f"{method} {url} failed: HTTP {e.code}\n{detail}")


def get_access_token(auth_url, client_id, client_secret, tsg_id):
    body = urllib.parse.urlencode(
        {"scope": f"tsg_id:{tsg_id}", "grant_type": "client_credentials"}
    ).encode()
    req = urllib.request.Request(auth_url, data=body, method="POST")
    credentials = base64.b64encode(f"{client_id}:{client_secret}".encode()).decode()
    req.add_header("Authorization", f"Basic {credentials}")
    req.add_header("Content-Type", "application/x-www-form-urlencoded")
    try:
        with urllib.request.urlopen(req) as resp:
            payload = json.loads(resp.read())
    except urllib.error.HTTPError as e:
        detail = e.read().decode(errors="replace")
        fail(f"Token request to {auth_url} failed: HTTP {e.code}\n{detail}")
    token = payload.get("access_token")
    if not token:
        fail(f"Token response had no access_token: {payload}")
    return token


def main():
    missing = [name for name in REQUIRED_ENV if not env(name)]
    if missing:
        fail(f"Missing required environment variable(s): {', '.join(missing)}")

    auth_url = env("SCM_AUTH_URL")
    host = env("SCM_HOST")
    client_id = env("SCM_CLIENT_ID")
    client_secret = env("SCM_CLIENT_SECRET")
    tsg_id = env("SCM_TSG_ID")
    target_infra_bgp_as = env("TARGET_INFRA_BGP_AS").strip()
    target_infrastructure_subnet = env("TARGET_INFRASTRUCTURE_SUBNET").strip()

    if not target_infra_bgp_as and not target_infrastructure_subnet:
        print("No TARGET_INFRA_BGP_AS or TARGET_INFRASTRUCTURE_SUBNET set - nothing to do.")
        return

    token = get_access_token(auth_url, client_id, client_secret, tsg_id)
    api_headers = {"Authorization": f"Bearer {token}", "Accept": "application/json"}
    base_url = f"https://{host}/sse/config/v1/shared-infrastructure-settings"

    current = http_json("GET", base_url, api_headers)
    print("Current shared infrastructure settings:")
    print(json.dumps(redact(current), indent=2))

    # GET and PUT don't reliably agree on shape for every field, so rather
    # than round-tripping the whole GET response, only pass through fields
    # we've confirmed are safe as plain scalars/arrays. Notably excluded:
    # - "folder": read-only.
    # - "egress_ip_notification_url": this tenant's GET returns it as a
    #   nested PAN-OS-style object (e.g. {"msg": {"@status": ...}}) instead
    #   of the plain string the write schema expects - echoing it back 400s.
    # - "connector_application_blocks" / "connector_connector_blocks": GET
    #   returns bare lists, but the documented write schema wants
    #   {"member": [...]} objects with hyphenated key names - shape doesn't
    #   match cleanly enough to round-trip safely, so left untouched.
    passthrough_fields = (
        "infra_bgp_as",
        "infrastructure_subnet",
        "infrastructure_subnet_ipv6",
        "ipv6",
        "loopback_ips",
        "tunnel_monitor_ip_address",
        "captive_portal_redirect_ip_address",
        "api_key",
    )
    desired = {k: current[k] for k in passthrough_fields if current.get(k) is not None}
    changed = False

    if target_infra_bgp_as and current.get("infra_bgp_as") != target_infra_bgp_as:
        desired["infra_bgp_as"] = target_infra_bgp_as
        changed = True

    if (
        target_infrastructure_subnet
        and current.get("infrastructure_subnet") != target_infrastructure_subnet
    ):
        desired["infrastructure_subnet"] = target_infrastructure_subnet
        changed = True

    if not changed:
        print("Requested values already match live settings - no update needed.")
        return

    print("Updating shared infrastructure settings to:")
    print(json.dumps(redact(desired), indent=2))
    updated = http_json(
        "PUT",
        base_url,
        {**api_headers, "Content-Type": "application/json"},
        body=desired,
    )
    print("Update succeeded:")
    print(json.dumps(redact(updated), indent=2))


if __name__ == "__main__":
    main()
