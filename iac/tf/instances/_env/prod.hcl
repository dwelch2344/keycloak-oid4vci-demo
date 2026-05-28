locals {
  state_bucket = "my-tf-state-prod"
  aws_region   = "us-east-1"

  keycloak_url     = "https://keycloak.example.com"
  tls_insecure     = false

  realm_name          = "oid4vc-vci"
  issuer_backend_url  = "https://issuer.example.com/services"
  issuer_frontend_url = "https://issuer.example.com"
  test_client_url     = "https://wallet.example.com"
}
