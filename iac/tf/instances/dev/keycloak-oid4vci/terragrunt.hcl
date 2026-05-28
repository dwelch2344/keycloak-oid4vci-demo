include "root" {
  path = find_in_parent_folders()
}

locals {
  env = read_terragrunt_config(find_in_parent_folders("_env/dev.hcl"))
  e   = local.env.locals
}

terraform {
  source = "../../..//modules/keycloak-oid4vci"
}

inputs = {
  keycloak_url            = local.e.keycloak_url
  keycloak_admin_username = get_env("KC_ADMIN_USER")
  keycloak_admin_password = get_env("KC_ADMIN_PASS")
  tls_insecure            = local.e.tls_insecure

  realm_name                     = local.e.realm_name
  pre_authorized_code_lifespan_s = 120

  client_secret       = get_env("KC_CLIENT_SECRET")
  issuer_backend_url  = local.e.issuer_backend_url
  issuer_frontend_url = local.e.issuer_frontend_url
  test_client_url     = local.e.test_client_url

  demo_users = {
    alice = {
      first_name = "Alice"
      last_name  = "Example"
      email      = "alice@example.local"
      password   = get_env("KC_DEMO_USER_PASS")
    }
  }
}
