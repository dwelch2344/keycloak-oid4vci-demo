locals {
  state_bucket = "my-tf-state-dev"
  aws_region   = "us-east-1"

  keycloak_url     = "https://keycloak.dev.example.com"
  tls_insecure     = false

  realm_name          = "oid4vc-vci"
  issuer_backend_url  = "https://issuer.dev.example.com/services"
  issuer_frontend_url = "https://issuer.dev.example.com"
  test_client_url     = "https://wallet.dev.example.com"
}
