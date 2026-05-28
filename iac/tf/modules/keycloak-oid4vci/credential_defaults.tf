# Default credential type definitions, mirroring src/config/client-scope-config.json.
# Override var.credential_types to replace these entirely, or leave null to use them.

locals {
  effective_credential_types = var.credential_types != null ? var.credential_types : local.default_credential_types

  default_credential_types = [
    {
      name     = "IdentityCredential"
      protocol = "oid4vc"
      attributes = {
        "include.in.token.scope"                              = "true"
        "vc.credential_configuration_id"                     = "IdentityCredential"
        "vc.credential_identifier"                           = "IdentityCredential"
        "vc.format"                                          = "dc+sd-jwt"
        "vc.expiry_in_seconds"                               = "31536000"
        "vc.verifiable_credential_type"                      = "https://credentials.example.com/identity_credential"
        "vc.supported_credential_types"                      = "identity_credential"
        "vc.credential_contexts"                             = "https://credentials.example.com/identity_credential"
        "vc.cryptographic_binding_methods_supported"         = "jwk"
        "vc.credential_signing_alg"                          = "ES256"
        "vc.display"                                         = "[{\"name\": \"Identity Credential\"}]"
        "vc.sd_jwt.number_of_decoys"                         = "2"
        "vc.credential_build_config.sd_jwt.visible_claims"   = "id,sub,iat,nbf,exp,jti"
        "vc.credential_build_config.hash_algorithm"          = "sha-256"
        "vc.credential_build_config.token_jws_type"          = "dc+sd-jwt"
        "vc.include_in_metadata"                             = "true"
        "vc.binding_required"                                = "true"
        "vc.binding_methods_supported"                       = "jwk"
        "vc.binding_required_proof_types"                    = "jwt"
      }
      protocolMappers = [
        { name = "given_name-mapper",  protocol = "oid4vc", protocolMapper = "oid4vc-user-attribute-mapper",    config = { "claim.name" = "given_name",  "userAttribute" = "firstName", "vc.mandatory" = "false" } },
        { name = "family_name-mapper", protocol = "oid4vc", protocolMapper = "oid4vc-user-attribute-mapper",    config = { "claim.name" = "family_name", "userAttribute" = "lastName",  "vc.mandatory" = "false" } },
        { name = "birthdate-mapper",   protocol = "oid4vc", protocolMapper = "oid4vc-user-attribute-mapper",    config = { "claim.name" = "birthdate",   "userAttribute" = "birthdate", "vc.mandatory" = "false" } },
        { name = "username-mapper",    protocol = "oid4vc", protocolMapper = "oid4vc-user-attribute-mapper",    config = { "claim.name" = "username",    "userAttribute" = "username" } },
        { name = "id-mapper-identity", protocol = "oid4vc", protocolMapper = "oid4vc-subject-id-mapper",        config = { "claim.name" = "sub",         "userAttribute" = "id" } },
        { name = "iat-mapper-identity",protocol = "oid4vc", protocolMapper = "oid4vc-issued-at-time-claim-mapper", config = { "claim.name" = "iat", "truncateToTimeUnit" = "HOURS", "valueSource" = "COMPUTE" } },
        { name = "nbf-mapper-identity",protocol = "oid4vc", protocolMapper = "oid4vc-issued-at-time-claim-mapper", config = { "claim.name" = "nbf", "valueSource" = "COMPUTE" } },
      ]
    },
    {
      name     = "KMACredential"
      protocol = "oid4vc"
      attributes = {
        "include.in.token.scope"                              = "true"
        "vc.credential_configuration_id"                     = "KMACredential"
        "vc.credential_identifier"                           = "KMACredential"
        "vc.format"                                          = "dc+sd-jwt"
        "vc.expiry_in_seconds"                               = "31536000"
        "vc.verifiable_credential_type"                      = "person_vct"
        "vc.supported_credential_types"                      = "person_vct"
        "vc.credential_contexts"                             = "person_vct"
        "vc.cryptographic_binding_methods_supported"         = "jwk"
        "vc.credential_signing_alg"                          = "ES256"
        "vc.display"                                         = "[{\"locale\":\"en-US\",\"name\":\"KMA Credential\"}]"
        "vc.sd_jwt.number_of_decoys"                         = "2"
        "vc.credential_build_config.sd_jwt.visible_claims"   = "id,sub,iat,nbf,exp,jti"
        "vc.credential_build_config.hash_algorithm"          = "sha-256"
        "vc.credential_build_config.token_jws_type"          = "dc+sd-jwt"
        "vc.include_in_metadata"                             = "true"
        "vc.binding_required"                                = "true"
        "vc.binding_methods_supported"                       = "jwk"
        "vc.binding_required_proof_types"                    = "jwt"
      }
      protocolMappers = [
        { name = "id-mapper-kma",         protocol = "oid4vc", protocolMapper = "oid4vc-subject-id-mapper",          config = { "claim.name" = "sub",               "userAttribute" = "id" } },
        { name = "first-name-mapper-kma", protocol = "oid4vc", protocolMapper = "oid4vc-user-attribute-mapper",      config = { "claim.name" = "first_name",        "userAttribute" = "firstName" } },
        { name = "last-name-mapper-kma",  protocol = "oid4vc", protocolMapper = "oid4vc-user-attribute-mapper",      config = { "claim.name" = "last_name",         "userAttribute" = "lastName" } },
        { name = "username-mapper-kma",   protocol = "oid4vc", protocolMapper = "oid4vc-user-attribute-mapper",      config = { "claim.name" = "username",          "userAttribute" = "username" } },
        { name = "member-id-mapper-kma",  protocol = "oid4vc", protocolMapper = "oid4vc-user-attribute-mapper",      config = { "claim.name" = "member_id",         "userAttribute" = "member_id" } },
        { name = "person-mapper-kma",     protocol = "oid4vc", protocolMapper = "oid4vc-static-claim-mapper",        config = { "claim.name" = "person",            "staticValue" = "Person" } },
        { name = "iat-mapper-kma",        protocol = "oid4vc", protocolMapper = "oid4vc-issued-at-time-claim-mapper", config = { "claim.name" = "iat", "truncateToTimeUnit" = "HOURS", "valueSource" = "COMPUTE" } },
        { name = "nbf-mapper-kma",        protocol = "oid4vc", protocolMapper = "oid4vc-issued-at-time-claim-mapper", config = { "claim.name" = "nbf", "valueSource" = "COMPUTE" } },
      ]
    },
    {
      name     = "SteuerberaterCredential"
      protocol = "oid4vc"
      attributes = {
        "include.in.token.scope"                              = "true"
        "vc.credential_configuration_id"                     = "SteuerberaterCredential"
        "vc.credential_identifier"                           = "SteuerberaterCredential"
        "vc.format"                                          = "dc+sd-jwt"
        "vc.expiry_in_seconds"                               = "31536000"
        "vc.verifiable_credential_type"                      = "stbk_westfalen_lippe"
        "vc.supported_credential_types"                      = "stbk_westfalen_lippe"
        "vc.credential_contexts"                             = "stbk_westfalen_lippe"
        "vc.cryptographic_binding_methods_supported"         = "jwk"
        "vc.credential_signing_alg"                          = "ES256"
        "vc.display"                                         = "[{\"locale\":\"en-US\",\"name\":\"Steuerberater Credential\"}]"
        "vc.sd_jwt.number_of_decoys"                         = "2"
        "vc.credential_build_config.sd_jwt.visible_claims"   = "id,sub,iat,nbf,exp,jti"
        "vc.credential_build_config.hash_algorithm"          = "sha-256"
        "vc.credential_build_config.token_jws_type"          = "dc+sd-jwt"
        "vc.include_in_metadata"                             = "true"
        "vc.binding_required"                                = "true"
        "vc.binding_methods_supported"                       = "jwk"
        "vc.binding_required_proof_types"                    = "jwt"
      }
      protocolMappers = [
        { name = "id-mapper-bsk",           protocol = "oid4vc", protocolMapper = "oid4vc-subject-id-mapper",          config = { "claim.name" = "sub",              "userAttribute" = "id" } },
        { name = "given_name-mapper-bsk",   protocol = "oid4vc", protocolMapper = "oid4vc-user-attribute-mapper",      config = { "claim.name" = "given_name",       "userAttribute" = "firstName" } },
        { name = "family_name-mapper-bsk",  protocol = "oid4vc", protocolMapper = "oid4vc-user-attribute-mapper",      config = { "claim.name" = "family_name",      "userAttribute" = "lastName" } },
        { name = "member_id-mapper-bsk",    protocol = "oid4vc", protocolMapper = "oid4vc-user-attribute-mapper",      config = { "claim.name" = "member_id",        "userAttribute" = "member_id" } },
        { name = "date_of_birth-mapper-bsk",protocol = "oid4vc", protocolMapper = "oid4vc-user-attribute-mapper",      config = { "claim.name" = "date_of_birth",    "userAttribute" = "birthdate" } },
        { name = "academic_title-mapper-bsk",protocol = "oid4vc", protocolMapper = "oid4vc-static-claim-mapper",       config = { "claim.name" = "academic_title",   "staticValue" = "N/A" } },
        { name = "username-mapper-bsk",     protocol = "oid4vc", protocolMapper = "oid4vc-user-attribute-mapper",      config = { "claim.name" = "username",         "userAttribute" = "username" } },
        { name = "iat-mapper-bsk",          protocol = "oid4vc", protocolMapper = "oid4vc-issued-at-time-claim-mapper", config = { "claim.name" = "iat", "truncateToTimeUnit" = "HOURS", "valueSource" = "COMPUTE" } },
        { name = "nbf-mapper-bsk",          protocol = "oid4vc", protocolMapper = "oid4vc-issued-at-time-claim-mapper", config = { "claim.name" = "nbf", "valueSource" = "COMPUTE" } },
      ]
    }
  ]
}
