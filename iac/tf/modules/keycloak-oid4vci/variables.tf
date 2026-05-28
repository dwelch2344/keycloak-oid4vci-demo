# ---------------------------------------------------------------------------
# Keycloak connection
# ---------------------------------------------------------------------------
variable "keycloak_url" {
  description = "Base URL of the Keycloak instance, e.g. https://keycloak.example.com"
  type        = string
}

variable "keycloak_admin_username" {
  description = "Bootstrap admin username (master realm)"
  type        = string
  sensitive   = true
}

variable "keycloak_admin_password" {
  description = "Bootstrap admin password (master realm)"
  type        = string
  sensitive   = true
}

variable "tls_insecure" {
  description = "Pass -k to curl; use for self-signed certs (local/dev only)"
  type        = bool
  default     = false
}

# ---------------------------------------------------------------------------
# Realm
# ---------------------------------------------------------------------------
variable "realm_name" {
  description = "Name of the OID4VCI realm to create"
  type        = string
  default     = "oid4vc-vci"
}

variable "pre_authorized_code_lifespan_s" {
  description = "Lifespan in seconds for pre-authorized codes"
  type        = number
  default     = 120
}

# ---------------------------------------------------------------------------
# Clients
# ---------------------------------------------------------------------------
variable "client_secret" {
  description = "Secret for the openid4vc-rest-api confidential client"
  type        = string
  sensitive   = true
}

variable "issuer_backend_url" {
  description = "Backend URL of the issuer service (added to redirectUris/webOrigins)"
  type        = string
  default     = "https://issuer.example.com/services"
}

variable "issuer_frontend_url" {
  description = "Frontend URL of the issuer service (post-logout redirect)"
  type        = string
  default     = "https://issuer.example.com"
}

variable "test_client_url" {
  description = "URL of the demo public client (oid4vc-demo-public)"
  type        = string
  default     = "http://localhost:4200"
}

# ---------------------------------------------------------------------------
# Users
# ---------------------------------------------------------------------------
variable "demo_users" {
  description = "Map of demo users to create. Key = username."
  type = map(object({
    first_name = string
    last_name  = string
    email      = string
    password   = string
  }))
  default = {
    alice = {
      first_name = "Francis"
      last_name  = "Pouatcha"
      email      = "fpo@mail.de"
      password   = "alice"
    }
  }
}

variable "enable_credential_offer_create_role" {
  description = "Assign the credential-offer-create realm role to demo users"
  type        = bool
  default     = true
}

# ---------------------------------------------------------------------------
# OID4VC credential types
# Passed as-is to the Keycloak client-scopes Admin REST API.
# Mirrors src/config/client-scope-config.json — override to customise.
# ---------------------------------------------------------------------------
variable "credential_types" {
  description = "List of OID4VC client scope objects (protocol: oid4vc) to create"
  type        = any
  default     = null # falls back to local.default_credential_types
}
