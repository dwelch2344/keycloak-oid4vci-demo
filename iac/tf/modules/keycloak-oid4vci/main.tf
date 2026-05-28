# ---------------------------------------------------------------------------
# Realm
# ---------------------------------------------------------------------------
resource "keycloak_realm" "this" {
  realm   = var.realm_name
  enabled = true

  # preAuthorizedCodeLifespanS lives in realm.attributes (the YAML-style bag).
  # verifiableCredentialsEnabled is a first-class realm field not yet modelled
  # by the Terraform provider; it is patched via null_resource below.
  attributes = {
    preAuthorizedCodeLifespanS = tostring(var.pre_authorized_code_lifespan_s)
  }
}

# verifiableCredentialsEnabled must be set via the Admin REST API because
# the mrparkers/keycloak provider does not expose it as a native field.
resource "null_resource" "enable_vc" {
  triggers = {
    realm_id = keycloak_realm.this.id
  }

  provisioner "local-exec" {
    environment = {
      KC_URL     = var.keycloak_url
      KC_REALM   = var.realm_name
      KC_USER    = var.keycloak_admin_username
      KC_PASS    = var.keycloak_admin_password
      CURL_EXTRA = var.tls_insecure ? "-k" : ""
    }
    command = <<-EOT
      set -e
      TOKEN=$(curl $CURL_EXTRA -sf -X POST "$KC_URL/realms/master/protocol/openid-connect/token" \
        -d "client_id=admin-cli&username=$KC_USER&password=$KC_PASS&grant_type=password" \
        | jq -r '.access_token')
      curl $CURL_EXTRA -sf -X PUT "$KC_URL/admin/realms/$KC_REALM" \
        -H "Authorization: Bearer $TOKEN" \
        -H "Content-Type: application/json" \
        -d '{"verifiableCredentialsEnabled":true}'
    EOT
  }
}

# ---------------------------------------------------------------------------
# Key providers (Keycloak-generated — no PKCS12 file needed)
# ---------------------------------------------------------------------------
resource "keycloak_realm_keystore_ecdsa_generated" "ecdsa" {
  realm_id  = keycloak_realm.this.id
  name      = "ecdsa-issuer-key"
  enabled   = true
  active    = true
  priority            = 200
  elliptic_curve_key = "P-256"
}

resource "keycloak_realm_keystore_rsa_generated" "rsa_sig" {
  realm_id  = keycloak_realm.this.id
  name      = "rsa-issuer-key"
  enabled   = true
  active    = true
  priority  = 200
  algorithm = "RS256"
  key_size  = 2048
}

# ---------------------------------------------------------------------------
# Clients
# ---------------------------------------------------------------------------
resource "keycloak_openid_client" "rest_api" {
  realm_id    = keycloak_realm.this.id
  client_id   = "openid4vc-rest-api"
  enabled     = true
  name        = "openid4vc-rest-api"
  description = "Confidential client for OID4VCI credential issuance flows"

  access_type                  = "CONFIDENTIAL"
  client_secret                = var.client_secret
  standard_flow_enabled        = true
  direct_access_grants_enabled = true
  full_scope_allowed           = true

  valid_redirect_uris = [
    "${var.issuer_backend_url}/*",
    "${var.keycloak_url}/callback",
  ]
  web_origins = [
    var.issuer_backend_url,
    var.keycloak_url,
  ]

  valid_post_logout_redirect_uris = [var.issuer_frontend_url, "${var.issuer_frontend_url}/*"]

  extra_config = {
    "oid4vci.enabled" = "true"
  }
}

resource "keycloak_openid_client" "demo_public" {
  realm_id    = keycloak_realm.this.id
  client_id   = "oid4vc-demo-public"
  enabled     = true
  name        = "oid4vc-demo-public"
  description = "Public client for demo / wallet front-end"

  access_type           = "PUBLIC"
  standard_flow_enabled = true
  full_scope_allowed    = true

  valid_redirect_uris = ["${var.test_client_url}/*"]
  web_origins         = [var.test_client_url]

  valid_post_logout_redirect_uris = [var.test_client_url, "${var.test_client_url}/*"]

  extra_config = {
    "oid4vci.enabled" = "true"
  }
}

# ---------------------------------------------------------------------------
# Demo users
# ---------------------------------------------------------------------------
resource "keycloak_user" "demo" {
  for_each = var.demo_users

  realm_id   = keycloak_realm.this.id
  username   = each.key
  enabled    = true
  first_name = each.value.first_name
  last_name  = each.value.last_name
  email      = each.value.email

  initial_password {
    value     = each.value.password
    temporary = false
  }
}

data "keycloak_role" "credential_offer_create" {
  realm_id   = keycloak_realm.this.id
  name       = "credential-offer-create"
  depends_on = [null_resource.enable_vc]
}

resource "keycloak_user_roles" "demo_offer_create" {
  for_each = var.enable_credential_offer_create_role ? var.demo_users : {}

  realm_id = keycloak_realm.this.id
  user_id  = keycloak_user.demo[each.key].id

  role_ids   = [data.keycloak_role.credential_offer_create.id]
  exhaustive = false
}
