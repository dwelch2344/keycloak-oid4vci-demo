output "realm_id" {
  description = "Internal Keycloak ID of the created realm"
  value       = keycloak_realm.this.id
}

output "realm_name" {
  description = "Name of the created realm"
  value       = keycloak_realm.this.realm
}

output "issuer_url" {
  description = "OID4VCI issuer URL (used as iss claim in credentials)"
  value       = "${var.keycloak_url}/realms/${var.realm_name}"
}

output "credential_issuer_metadata_url" {
  description = "Well-known endpoint for OID4VCI credential issuer metadata"
  value       = "${var.keycloak_url}/.well-known/openid-credential-issuer/realms/${var.realm_name}"
}

output "rest_api_client_id" {
  description = "client_id of the openid4vc-rest-api client"
  value       = keycloak_openid_client.rest_api.client_id
}

output "demo_public_client_id" {
  description = "client_id of the oid4vc-demo-public client"
  value       = keycloak_openid_client.demo_public.client_id
}

output "credential_type_names" {
  description = "Names of the OID4VC credential types configured"
  value       = [for s in local.effective_credential_types : s.name]
}
