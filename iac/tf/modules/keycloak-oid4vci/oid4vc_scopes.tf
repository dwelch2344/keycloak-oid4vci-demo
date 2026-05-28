# ---------------------------------------------------------------------------
# OID4VC client scopes
#
# The mrparkers/keycloak provider only manages openid-connect client scopes.
# OID4VC scopes (protocol = "oid4vc") must be created via the Admin REST API.
# Each scope is idempotent: the script checks whether it already exists before
# posting. Destroy is a no-op here — Keycloak cascades deletion when the realm
# is destroyed by the Terraform provider above.
# ---------------------------------------------------------------------------

locals {
  # Inject the issuer DID (realm URL) into each scope's attributes
  scopes_with_did = [
    for s in local.effective_credential_types : merge(s, {
      attributes = merge(s.attributes, {
        "vc.issuer_did" = "${var.keycloak_url}/realms/${var.realm_name}"
      })
    })
  ]

  # Keyed map for for_each
  scopes_by_name = { for s in local.scopes_with_did : s.name => s }
}

resource "null_resource" "oid4vc_scope" {
  for_each = local.scopes_by_name

  triggers = {
    scope_json   = jsonencode(each.value)
    realm        = var.realm_name
    keycloak_url = var.keycloak_url
    realm_id     = keycloak_realm.this.id   # re-run if realm is recreated
    vc_enabled   = null_resource.enable_vc.id
  }

  provisioner "local-exec" {
    environment = {
      KC_URL     = var.keycloak_url
      KC_REALM   = var.realm_name
      KC_USER    = var.keycloak_admin_username
      KC_PASS    = var.keycloak_admin_password
      SCOPE_JSON = jsonencode(each.value)
      CURL_EXTRA = var.tls_insecure ? "-k" : ""
    }
    command = <<-EOT
      set -e
      TOKEN=$(curl $CURL_EXTRA -sf -X POST \
        "$KC_URL/realms/master/protocol/openid-connect/token" \
        -d "client_id=admin-cli&username=$KC_USER&password=$KC_PASS&grant_type=password" \
        | jq -r '.access_token')

      SCOPE_NAME=$(echo "$SCOPE_JSON" | jq -r '.name')

      EXISTING_ID=$(curl $CURL_EXTRA -sf \
        "$KC_URL/admin/realms/$KC_REALM/client-scopes" \
        -H "Authorization: Bearer $TOKEN" \
        | jq -r --arg n "$SCOPE_NAME" '.[] | select(.name == $n) | .id')

      if [ -z "$EXISTING_ID" ]; then
        curl $CURL_EXTRA -sf -X POST \
          "$KC_URL/admin/realms/$KC_REALM/client-scopes" \
          -H "Authorization: Bearer $TOKEN" \
          -H "Content-Type: application/json" \
          -d "$SCOPE_JSON"
        echo "Created OID4VC scope: $SCOPE_NAME"
      else
        echo "OID4VC scope already exists: $SCOPE_NAME ($EXISTING_ID)"
      fi
    EOT
  }
}

# ---------------------------------------------------------------------------
# Assign every OID4VC scope as an optional scope on both clients
# ---------------------------------------------------------------------------
resource "null_resource" "assign_scope" {
  for_each = local.scopes_by_name

  triggers = {
    scope_name     = each.key
    rest_api_id    = keycloak_openid_client.rest_api.id
    demo_public_id = keycloak_openid_client.demo_public.id
    scope_created  = null_resource.oid4vc_scope[each.key].id
  }

  provisioner "local-exec" {
    environment = {
      KC_URL         = var.keycloak_url
      KC_REALM       = var.realm_name
      KC_USER        = var.keycloak_admin_username
      KC_PASS        = var.keycloak_admin_password
      SCOPE_NAME     = each.key
      CURL_EXTRA     = var.tls_insecure ? "-k" : ""
      # mrparkers/keycloak IDs are "realm/uuid" — strip the realm prefix in shell
      REST_API_RID   = keycloak_openid_client.rest_api.id
      DEMO_PUB_RID   = keycloak_openid_client.demo_public.id
    }
    command = <<-EOT
      set -e
      TOKEN=$(curl $CURL_EXTRA -sf -X POST \
        "$KC_URL/realms/master/protocol/openid-connect/token" \
        -d "client_id=admin-cli&username=$KC_USER&password=$KC_PASS&grant_type=password" \
        | jq -r '.access_token')

      SCOPE_ID=$(curl $CURL_EXTRA -sf \
        "$KC_URL/admin/realms/$KC_REALM/client-scopes" \
        -H "Authorization: Bearer $TOKEN" \
        | jq -r --arg n "$SCOPE_NAME" '.[] | select(.name == $n) | .id')

      [ -z "$SCOPE_ID" ] && { echo "ERROR: scope $SCOPE_NAME not found" >&2; exit 1; }

      assign() {
        local UUID
        UUID=$(echo "$1" | cut -d/ -f2)
        ASSIGNED=$(curl $CURL_EXTRA -sf \
          "$KC_URL/admin/realms/$KC_REALM/clients/$UUID/optional-client-scopes" \
          -H "Authorization: Bearer $TOKEN" \
          | jq -r --arg s "$SCOPE_ID" '.[] | select(.id == $s) | .id')
        if [ -z "$ASSIGNED" ]; then
          curl $CURL_EXTRA -sf -X PUT \
            "$KC_URL/admin/realms/$KC_REALM/clients/$UUID/optional-client-scopes/$SCOPE_ID" \
            -H "Authorization: Bearer $TOKEN"
          echo "Assigned $SCOPE_NAME → $UUID"
        else
          echo "$SCOPE_NAME already on $UUID"
        fi
      }

      assign "$REST_API_RID"
      assign "$DEMO_PUB_RID"
    EOT
  }
}
