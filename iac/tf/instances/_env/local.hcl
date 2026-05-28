locals {
  # Keycloak running via docker-compose (keycloak-ssi compose up -d)
  keycloak_url = "https://localhost:8443"
  tls_insecure = true   # self-signed cert from generate-kc-certs.sh

  realm_name         = "oid4vc-vci"
  issuer_backend_url = "https://localhost:8443"
  issuer_frontend_url = "https://localhost:8443"
  test_client_url    = "http://localhost:4200"
}
