# Root terragrunt.hcl
# Inherited by every child via `find_in_parent_folders()`.
# Sets remote state and common provider configuration.

locals {
  # Derive the current lane (local | dev | stage | prod) from the path.
  # Path convention: live/<lane>/<stack>/terragrunt.hcl
  path_parts = split("/", path_relative_to_include())
  lane        = local.path_parts[0]

  env = read_terragrunt_config(find_in_parent_folders("_env/${local.lane}.hcl"))
}

# ---------------------------------------------------------------------------
# Remote state
# local lane → local filesystem; all others → S3
# ---------------------------------------------------------------------------
remote_state {
  backend = local.lane == "local" ? "local" : "s3"

  generate = {
    path      = "backend.tf"
    if_exists = "overwrite_terragrunt"
  }

  config = local.lane == "local" ? {
    path = "${get_repo_root()}/iac/tf/.tfstate/${path_relative_to_include()}/terraform.tfstate"
  } : {
    bucket       = local.env.locals.state_bucket
    key          = "${path_relative_to_include()}/terraform.tfstate"
    region       = local.env.locals.aws_region
    encrypt      = true
    use_lockfile = true
  }
}

# ---------------------------------------------------------------------------
# Generate provider block so child stacks don't need to repeat it
# ---------------------------------------------------------------------------
generate "provider" {
  path      = "provider.tf"
  if_exists = "overwrite_terragrunt"
  contents  = <<-EOF
    provider "keycloak" {
      client_id     = "admin-cli"
      username      = var.keycloak_admin_username
      password      = var.keycloak_admin_password
      url           = var.keycloak_url
      tls_insecure_skip_verify = var.tls_insecure
    }
  EOF
}
