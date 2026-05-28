# Keycloak OID4VCI Demo

End-to-end demo of [OpenID for Verifiable Credential Issuance (OID4VCI)](https://openid.net/specs/openid-4-verifiable-credential-issuance-1_0.html) using Keycloak's built-in `oid4vc-vci` feature, introduced in Keycloak 26.

Heavily influenced by the `oid4vci-deployment` folder in [keycloak/keycloak-oauth-sig](https://github.com/keycloak/keycloak-oauth-sig).

---

## What this demonstrates

- **Pre-authorized code flow** — server-side issuance on behalf of a user (ROPC to get a user token → credential offer → wallet exchanges pre-auth code → presents key proof → receives SD-JWT VC)
- **Authorization code + PKCE flow** — interactive browser-based issuance
- **SD-JWT VC** (`dc+sd-jwt`) credential format with selective disclosure
- Three credential types out of the box: `IdentityCredential`, `KMACredential`, `SteuerberaterCredential`

## Architecture

```
docker-compose.yml          Keycloak 26 + Postgres, TLS on :8443
scripts/init.sh             Generates self-signed TLS cert via OpenSSL
iac/tf/
  modules/keycloak-oid4vci/ OpenTofu module — realm, clients, users, scopes, roles
  instances/
    _env/                   Per-environment values (URLs, flags)
    local/keycloak-oid4vci/ Terragrunt deployment target for local dev
    dev/ stage/ prod/       Remote environment deployment targets
src/
  oid4vci-client.ts         Typed client library (getUserToken, createCredentialOffer, …)
  issue-credential.ts       CLI entry point for both issuance flows
  verify-sd-jwt-vc.ts       Decodes and prints a received SD-JWT VC
```

## Prerequisites

- Docker + Docker Compose
- [mise](https://mise.jdx.dev/) to install the rest: `brew install mise`

With mise installed, run `mise install` at the project root to get the pinned versions of Node.js, OpenTofu, and Terragrunt (defined in [.mise.toml](.mise.toml)).

Terragrunt uses `get_repo_root()` (requires `git`). If this directory is not already inside a git repo, run `git init` at the project root once before applying.

## Quick start

### 1. Install Dependencies & Generate TLS certificates

```bash
npm install
npm run sh:init # this is idempotent, so can re-run as needed.
```

That'll create `.sensitive/keycloak-server.{crt|key}.pem` if missing, which docker compose mounts for keycloak's use.

### 2. Start Keycloak

Start by spinning up the docker compose network and tailing logs until keycloak is ready.

```bash
npm run dc:start
npm run dc:logs -f
```

- Keycloak will be live at `https://localhost:8443`
  - self-signed cert — expect a browser warning.
- Admin console at `https://localhost:8443/admin`
  - default credentials `admin` / `admin`.

### 3. Run Terragrunt

```bash
npm run tf:local apply
```

This creates the `oid4vc-vci` realm, both clients, the demo user `alice`, three credential types, and assigns the `credential-offer-create` role.

### 4. Install Node dependencies

```bash
npm install
```

### 5. Run the issuance flows

**Pre-authorized code flow:**

```bash
npm run issue:preauth
# or a specific credential type:
tsx src/issue-credential.ts preauth KMACredential
```

**Authorization code + PKCE flow** (interactive — opens a browser URL):

```bash
npm run issue:authcode
```

**Verify a received SD-JWT VC:**

```bash
npm run verify -- '<sd-jwt-string>'
# or
tsx src/verify-sd-jwt-vc.ts '<sd-jwt-string>'
```

See [docs/reference.md](docs/reference.md) for credential type details and environment variable overrides.

## Shutdown (but don't destroy data)

```bash
npm run dc:stop
```

## Tear down (🔥 destroy 🔥)

```bash
npm run dc:destroy
```

After a full reset, re-run steps 3–5 to reprovision.

## Credits

Adapted from the `oid4vci-deployment` folder in [keycloak/keycloak-oauth-sig](https://github.com/keycloak/keycloak-oauth-sig).
