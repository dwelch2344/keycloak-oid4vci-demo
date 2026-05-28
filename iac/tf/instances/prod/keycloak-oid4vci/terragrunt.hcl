include "root" {
  path = find_in_parent_folders("root.hcl")
}

locals {
  env = read_terragrunt_config(find_in_parent_folders("_env/prod.hcl"))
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
  pre_authorized_code_lifespan_s = 60

  client_secret       = get_env("KC_CLIENT_SECRET")
  issuer_backend_url  = local.e.issuer_backend_url
  issuer_frontend_url = local.e.issuer_frontend_url
  test_client_url     = local.e.test_client_url

  # No demo users in prod
  demo_users = {}

  enable_credential_offer_create_role = false

  # Override credential_types to use prod issuer domain in verifiable_credential_type URLs
  # credential_types = [ ... your prod-specific types ... ]
}
