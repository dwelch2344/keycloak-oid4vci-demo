import { generatePkce } from "./wallet.js";

// Local Keycloak uses a self-signed cert
process.env.NODE_TLS_REJECT_UNAUTHORIZED = "0";

// ── Config & types ───────────────────────────────────────────────────────────

export interface IssuerConfig {
  baseUrl: string;
  realm: string;
  clientId: string;
  clientSecret: string;
}

export interface TokenResponse {
  access_token: string;
  token_type: string;
  expires_in: number;
  c_nonce?: string;
  c_nonce_expires_in?: number;
}

export interface CredentialOffer {
  credential_issuer: string;
  credential_configuration_ids: string[];
  grants: {
    "urn:ietf:params:oauth:grant-type:pre-authorized_code": {
      "pre-authorized_code": string;
    };
  };
}

export interface PkceFlow {
  codeVerifier: string;
  authUrl: string;
}

// ── Internal helpers ─────────────────────────────────────────────────────────

function realmBase(cfg: IssuerConfig): string {
  return `${cfg.baseUrl}/realms/${cfg.realm}`;
}

async function postForm(url: string, params: Record<string, string>): Promise<Response> {
  return fetch(url, {
    method: "POST",
    headers: { "Content-Type": "application/x-www-form-urlencoded" },
    body: new URLSearchParams(params),
  });
}

async function assertOk(res: Response, context: string): Promise<void> {
  if (!res.ok) throw new Error(`${context}: HTTP ${res.status} — ${await res.text()}`);
}

// ── Pre-auth flow: step 1 ────────────────────────────────────────────────────

export async function getUserToken(
  cfg: IssuerConfig,
  username: string,
  password: string,
): Promise<string> {
  const res = await postForm(`${realmBase(cfg)}/protocol/openid-connect/token`, {
    client_id: cfg.clientId,
    client_secret: cfg.clientSecret,
    username,
    password,
    grant_type: "password",
    scope: "openid",
  });
  await assertOk(res, "getUserToken");
  const data = (await res.json()) as TokenResponse;
  return data.access_token;
}

// ── Pre-auth flow: step 2 ────────────────────────────────────────────────────

export async function createCredentialOffer(
  cfg: IssuerConfig,
  userToken: string,
  credentialConfigId: string,
  targetUser: string,
): Promise<CredentialOffer> {
  const url = new URL(`${realmBase(cfg)}/protocol/oid4vc/credential-offer-uri`);
  url.searchParams.set("credential_configuration_id", credentialConfigId);
  url.searchParams.set("username", targetUser);
  url.searchParams.set("pre_authorized", "true");

  const res = await fetch(url, { headers: { Authorization: `Bearer ${userToken}` } });
  await assertOk(res, "createCredentialOffer");
  const { issuer, nonce } = await res.json() as { issuer: string; nonce: string };

  const offerRes = await fetch(`${issuer}${nonce}`);
  await assertOk(offerRes, "createCredentialOffer (fetch offer)");
  return offerRes.json() as Promise<CredentialOffer>;
}

// ── Pre-auth flow: step 3 ────────────────────────────────────────────────────

export async function exchangePreAuthCode(
  cfg: IssuerConfig,
  preAuthCode: string,
): Promise<TokenResponse> {
  const res = await postForm(`${realmBase(cfg)}/protocol/openid-connect/token`, {
    client_id: cfg.clientId,
    client_secret: cfg.clientSecret,
    grant_type: "urn:ietf:params:oauth:grant-type:pre-authorized_code",
    "pre-authorized_code": preAuthCode,
  });
  await assertOk(res, "exchangePreAuthCode");
  return res.json() as Promise<TokenResponse>;
}

// ── Auth-code flow: step 1 ───────────────────────────────────────────────────

export function buildAuthUrl(
  cfg: IssuerConfig,
  credentialConfigId: string,
  redirectUri: string,
): PkceFlow {
  const { codeVerifier, codeChallenge } = generatePkce();

  const url = new URL(`${realmBase(cfg)}/protocol/openid-connect/auth`);
  url.searchParams.set("client_id", cfg.clientId);
  url.searchParams.set("response_type", "code");
  url.searchParams.set("scope", `openid ${credentialConfigId}`);
  url.searchParams.set("redirect_uri", redirectUri);
  url.searchParams.set("code_challenge", codeChallenge);
  url.searchParams.set("code_challenge_method", "S256");

  return { codeVerifier, authUrl: url.toString() };
}

// ── Auth-code flow: step 3 ───────────────────────────────────────────────────

export async function exchangeAuthCode(
  cfg: IssuerConfig,
  code: string,
  codeVerifier: string,
  redirectUri: string,
): Promise<TokenResponse> {
  const res = await postForm(`${realmBase(cfg)}/protocol/openid-connect/token`, {
    client_id: cfg.clientId,
    client_secret: cfg.clientSecret,
    grant_type: "authorization_code",
    code,
    redirect_uri: redirectUri,
    code_verifier: codeVerifier,
  });
  await assertOk(res, "exchangeAuthCode");
  return res.json() as Promise<TokenResponse>;
}

// ── Shared step 4a ───────────────────────────────────────────────────────────

export async function fetchCNonce(cfg: IssuerConfig): Promise<string> {
  const res = await fetch(`${realmBase(cfg)}/protocol/oid4vc/nonce`, { method: "POST" });
  await assertOk(res, "fetchCNonce");
  const data = (await res.json()) as { c_nonce: string };
  return data.c_nonce;
}

export async function resolveCNonce(
  cfg: IssuerConfig,
  tokenResponse: TokenResponse,
): Promise<string> {
  return tokenResponse.c_nonce ?? fetchCNonce(cfg);
}

// ── Shared step 5 ────────────────────────────────────────────────────────────

export async function requestCredential(
  cfg: IssuerConfig,
  accessToken: string,
  credentialConfigId: string,
  keyProof: string,
): Promise<string> {
  const res = await fetch(`${realmBase(cfg)}/protocol/oid4vc/credential`, {
    method: "POST",
    headers: {
      Authorization: `Bearer ${accessToken}`,
      "Content-Type": "application/json",
    },
    body: JSON.stringify({
      format: "dc+sd-jwt",
      credential_configuration_id: credentialConfigId,
      proof: { proof_type: "jwt", jwt: keyProof },
    }),
  });
  await assertOk(res, "requestCredential");
  const data = (await res.json()) as { credentials: { credential: string }[] };
  const [{ credential }] = data.credentials;
  return credential;
}

// ── OOP wrapper ──────────────────────────────────────────────────────────────


interface Binder<F extends Function = Function> {
  (fn: F): F
}


export function createClient(cfg: IssuerConfig) {
  // TODO: infer the type returned, so getUserToken isn't just "Function"
  const binder: Binder = (fn) => fn.bind(null, cfg)

  return {
    getUserToken:          binder(getUserToken),
    // getUserToken:          getUserToken.bind(null, cfg),
    createCredentialOffer: createCredentialOffer.bind(null, cfg),
    exchangePreAuthCode:   exchangePreAuthCode.bind(null, cfg),
    buildAuthUrl:          buildAuthUrl.bind(null, cfg),
    exchangeAuthCode:      exchangeAuthCode.bind(null, cfg),
    resolveCNonce:         resolveCNonce.bind(null, cfg),
    requestCredential:     requestCredential.bind(null, cfg),
  };
}

export type OID4VCIClient = ReturnType<typeof createClient>;
