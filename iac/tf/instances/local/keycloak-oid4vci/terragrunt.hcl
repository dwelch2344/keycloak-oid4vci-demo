include "root" {
  path = find_in_parent_folders("root.hcl")
}

locals {
  env = read_terragrunt_config(find_in_parent_folders("_env/local.hcl"))
  e   = local.env.locals
}

terraform {
  source = "../../..//modules/keycloak-oid4vci"
}

inputs = {
  # Connection — admin creds come from env vars or a local secrets file.
  # Export KC_ADMIN_USER and KC_ADMIN_PASS before running terragrunt.
  keycloak_url            = local.e.keycloak_url
  keycloak_admin_username = get_env("KC_ADMIN_USER", "admin")
  keycloak_admin_password = get_env("KC_ADMIN_PASS", "admin")
  tls_insecure            = local.e.tls_insecure

  # Realm
  realm_name                     = local.e.realm_name
  pre_authorized_code_lifespan_s = 120

  # Clients
  client_secret       = get_env("KC_CLIENT_SECRET", "demo-client-secret")
  issuer_backend_url  = local.e.issuer_backend_url
  issuer_frontend_url = local.e.issuer_frontend_url
  test_client_url     = local.e.test_client_url

  # Demo users (matches existing keycloak-ssi setup)
  demo_users = {
    alice = {
      first_name = "Alice"
      last_name  = "Example"
      email      = "alice@example.local"
      password   = get_env("KC_DEMO_USER_PASS", "alice")
    }
  }

  # credential_types left at default (IdentityCredential, KMACredential, SteuerberaterCredential)
}
