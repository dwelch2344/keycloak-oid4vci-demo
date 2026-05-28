locals {
  state_bucket = "my-tf-state-stage"
  aws_region   = "us-east-1"

  keycloak_url     = "https://keycloak.stage.example.com"
  tls_insecure     = false

  realm_name          = "oid4vc-vci"
  issuer_backend_url  = "https://issuer.stage.example.com/services"
  issuer_frontend_url = "https://issuer.stage.example.com"
  test_client_url     = "https://wallet.stage.example.com"
}
