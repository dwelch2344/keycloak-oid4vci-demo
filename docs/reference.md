# Reference

## Credential types

| Name                      | Format      | Visible claims                                            |
| ------------------------- | ----------- | --------------------------------------------------------- |
| `IdentityCredential`      | `dc+sd-jwt` | `given_name`, `family_name`, `birthdate`, `username`      |
| `KMACredential`           | `dc+sd-jwt` | `first_name`, `last_name`, `username`, `member_id`        |
| `SteuerberaterCredential` | `dc+sd-jwt` | `given_name`, `family_name`, `member_id`, `date_of_birth` |

All credentials are signed with ES256 (P-256), include 2 decoy disclosures, and are valid for 1 year.

To issue a specific type, pass it as the second argument:

```bash
tsx src/issue-credential.ts preauth KMACredential
```

## Environment variables

| Variable              | Default              | Description                            |
| --------------------- | -------------------- | -------------------------------------- |
| `KC_ADMIN_USER`       | `admin`              | Keycloak master realm admin username   |
| `KC_ADMIN_PASS`       | `admin`              | Keycloak master realm admin password   |
| `KC_CLIENT_SECRET`    | `demo-client-secret` | Secret for `openid4vc-rest-api` client |
| `KC_DEMO_USER_PASS`   | `alice`              | Password for the `alice` demo user     |
| `KEYCLOAK_HTTPS_PORT` | `8443`               | HTTPS port exposed by Docker Compose   |
| `KEYCLOAK_IMAGE_TAG`  | `26.5.0`             | Keycloak image version                 |
