import { createInterface } from "node:readline/promises";
import { stdin as input, stdout as output } from "node:process";

import { createClient } from "./oid4vci-client.js";
import { generateWalletKeyPair, buildKeyProof } from "./wallet.js";

const demo = {
  username: process.env.KC_DEMO_USER_ACCOUNT ?? 'alice',
  password: process.env.KC_DEMO_USER_PASS ?? 'alice',
}

const client = createClient({
  baseUrl: "https://localhost:8443",
  realm: "oid4vc-vci",
  clientId: "openid4vc-rest-api",
  clientSecret: "demo-client-secret",
});

const CREDENTIAL_TYPE = process.argv[3] ?? "IdentityCredential";
const ISSUER_URL = "https://localhost:8443/realms/oid4vc-vci";

// ── Pre-Authorized Code Flow ─────────────────────────────────────────────────

async function preAuthFlow(): Promise<void> {
  console.log(`\n=== Pre-Authorized Code Flow (${CREDENTIAL_TYPE}) ===\n`);

  // 1. Get user token via ROPC so we can call the credential-offer endpoint on
  //    behalf of a specific user. This is an admin/server-side call — a real
  //    issuer backend would do this, not the wallet.
  console.log("1. Getting user token (ROPC)...");
  const userToken = await client.getUserToken(demo.username, demo.password);
  console.log("   ✓ user token acquired");

  // 2. Ask Keycloak to mint a credential offer for alice. The response
  //    contains a pre-authorized_code that acts as a one-time grant.
  console.log("\n2. Creating credential offer...");
  const offer = await client.createCredentialOffer(userToken, CREDENTIAL_TYPE, "alice");
  const preAuthCode =
    offer.grants["urn:ietf:params:oauth:grant-type:pre-authorized_code"]["pre-authorized_code"];
  console.log(`   ✓ pre-authorized_code: ${preAuthCode.slice(0, 24)}...`);

  // 3. The wallet exchanges the pre-auth code for an access token scoped to
  //    credential issuance. Keycloak returns a c_nonce here or via /nonce.
  console.log("\n3. Exchanging pre-auth code for access token...");
  const tokenResponse = await client.exchangePreAuthCode(preAuthCode);
  const cNonce = await client.resolveCNonce(tokenResponse);
  console.log(`   ✓ access token acquired`);
  console.log(`   ✓ c_nonce: ${cNonce}`);

  // 4. Generate a throw-away wallet key pair and sign a proof JWT over the
  //    c_nonce. This cryptographically binds the credential to this key.
  console.log("\n4. Generating wallet key pair and key proof...");
  const walletKeys = await generateWalletKeyPair();
  const keyProof = await buildKeyProof(ISSUER_URL, walletKeys, cNonce);
  console.log("   ✓ ES256 wallet key generated");
  console.log("   ✓ openid4vci-proof+jwt signed");

  // 5. Present the access token + key proof. Keycloak issues the SD-JWT VC
  //    with the wallet's public key embedded in the cnf.jwk claim.
  console.log("\n5. Requesting credential...");
  const credential = await client.requestCredential(tokenResponse.access_token, CREDENTIAL_TYPE, keyProof);
  console.log("   ✓ credential received\n");

  printCredential(credential);
}

// ── Authorization Code + PKCE Flow ──────────────────────────────────────────

async function authCodeFlow(): Promise<void> {
  console.log(`\n=== Authorization Code + PKCE Flow (${CREDENTIAL_TYPE}) ===\n`);

  const REDIRECT_URI = "https://localhost:8443/callback";

  // 1. Generate a PKCE code_verifier + code_challenge and build the auth URL.
  //    The verifier stays secret on the client; the challenge goes to Keycloak.
  console.log("1. Building PKCE authorization URL...");
  const { codeVerifier, authUrl } = client.buildAuthUrl(CREDENTIAL_TYPE, REDIRECT_URI);
  console.log("\nOpen this URL in your browser and log in:\n");
  console.log(`  ${authUrl}\n`);
  console.log(
    `After login Keycloak redirects to ${REDIRECT_URI}?code=<CODE>.`,
    `\nCopy the value of the full URL or after the 'code' query parameter.`,
  );

  // 2. User authenticates interactively — paste the code back here.
  const rl = createInterface({ input, output });
  let code = (await rl.question("\nPaste the authorization code: ")).trim();
  rl.close();

  if( code.startsWith('http://') || code.startsWith('https://')){
    console.log('\nParsing code from url:', code)
    code = URL.parse(code)?.searchParams.get('code')!
    console.log('\nParsing code from url:', code)
    if( !code ){
      throw new Error('Code not parsed from URL')
    }
  }

  // 3. Exchange the auth code + PKCE verifier for an access token. The verifier
  //    proves this client initiated the request, preventing code interception.
  console.log("\n3. Exchanging authorization code for access token...");
  const tokenResponse = await client.exchangeAuthCode(code, codeVerifier, REDIRECT_URI);
  const cNonce = await client.resolveCNonce(tokenResponse);
  console.log(`   ✓ access token acquired`);
  console.log(`   ✓ c_nonce: ${cNonce}`);

  // 4 & 5 are identical to the pre-auth flow from here.
  console.log("\n4. Generating wallet key pair and key proof...");
  const walletKeys = await generateWalletKeyPair();
  const keyProof = await buildKeyProof(ISSUER_URL, walletKeys, cNonce);
  console.log("   ✓ ES256 wallet key generated");
  console.log("   ✓ openid4vci-proof+jwt signed");

  console.log("\n5. Requesting credential...");
  const credential = await client.requestCredential(tokenResponse.access_token, CREDENTIAL_TYPE, keyProof);
  console.log("   ✓ credential received\n");

  printCredential(credential);
}

// ── Output ───────────────────────────────────────────────────────────────────

function printCredential(credential: string): void {
  const parts = credential.split("~").filter(Boolean);
  console.log("─── SD-JWT VC ──────────────────────────────────────────────────");
  console.log(credential);
  console.log(`\n(${parts.length - 1} disclosure blob(s) — pipe to verify-sd-jwt-vc.ts to decode)`);
  console.log(`\nRun:\n  npm run verify -- '${credential}'`);
}

// ── Entry point ──────────────────────────────────────────────────────────────

const flow = process.argv[2];

if (flow === "preauth") {
  preAuthFlow().catch((err: Error) => { console.error("\n✗", err.message); process.exit(1); });
} else if (flow === "authcode") {
  authCodeFlow().catch((err: Error) => { console.error("\n✗", err.message); process.exit(1); });
} else {
  console.error("Usage: npx tsx src/issue-credential.ts <preauth|authcode> [CredentialType]");
  console.error("       npx tsx src/issue-credential.ts preauth IdentityCredential");
  process.exit(1);
}
