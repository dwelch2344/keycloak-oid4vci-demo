import * as jose from "jose";
import { createHash } from "node:crypto";

// Keycloak runs on localhost with a self-signed cert — skip TLS verification for local dev
process.env.NODE_TLS_REJECT_UNAUTHORIZED = "0";

const JWKS_URI =
  "https://localhost:8443/realms/oid4vc-vci/protocol/openid-connect/certs";

// Credential from the issuance flow — or pass one as a CLI arg
const DEFAULT_CREDENTIAL = process.argv[2]

if(!DEFAULT_CREDENTIAL){
  throw new Error('Provide the credential as an argument')
}

interface SdJwtPayload extends jose.JWTPayload {
  _sd: string[];
  _sd_alg: string;
  vct: string;
  cnf?: { jwk: jose.JWK };
}

interface Disclosure {
  blob: string;
  salt: string;
  claimName: string;
  claimValue: unknown;
  digestMatched: boolean;
}

function decodeDisclosures(blobs: string[], sdDigests: string[]): Disclosure[] {
  return blobs.map((blob) => {
    const [salt, claimName, claimValue] = JSON.parse(
      Buffer.from(blob, "base64url").toString()
    ) as [string, string, unknown];

    // Per SD-JWT spec: hash the raw base64url blob string (not the decoded JSON)
    const digest = createHash("sha256").update(blob).digest("base64url");

    return { blob, salt, claimName, claimValue, digestMatched: sdDigests.includes(digest) };
  });
}

async function main() {
  const credential = DEFAULT_CREDENTIAL.trim();

  // SD-JWT format: <issuer-jwt>~<disclosure>~<disclosure>~[<kb-jwt>]
  const parts = credential.split("~").filter(Boolean);
  const issuerJwt = parts[0];
  const disclosureBlobs = parts.slice(1);

  // ── 1. Fetch JWKS and verify the issuer JWT signature ──────────────────────
  console.log(`\nFetching JWKS from ${JWKS_URI} ...`);
  const JWKS = jose.createRemoteJWKSet(new URL(JWKS_URI));

  const { payload, protectedHeader } = await jose.jwtVerify<SdJwtPayload>(
    issuerJwt,
    JWKS,
    { algorithms: ["ES256"] }
  );

  console.log("✓ Issuer signature valid");
  console.log(`  kid : ${protectedHeader.kid}`);
  console.log(`  typ : ${protectedHeader.typ}`);

  // ── 2. Base claims ──────────────────────────────────────────────────────────
  console.log("\n── Base claims ────────────────────────────────────────────────");
  console.log(`  iss : ${payload.iss}`);
  console.log(`  sub : ${payload.sub}`);
  console.log(`  vct : ${payload.vct}`);
  console.log(`  jti : ${payload.jti}`);
  console.log(`  iat : ${new Date((payload.iat ?? 0) * 1000).toISOString()}`);
  console.log(`  exp : ${new Date((payload.exp ?? 0) * 1000).toISOString()}`);
  if (payload.cnf?.jwk) {
    console.log(`  cnf.jwk (holder key): kty=${payload.cnf.jwk.kty} crv=${payload.cnf.jwk.crv}`);
  }

  // ── 3. Selective disclosures ────────────────────────────────────────────────
  console.log("\n── Selective disclosures ──────────────────────────────────────");
  console.log(`  _sd_alg : ${payload._sd_alg}`);
  console.log(`  ${payload._sd.length} digest(s) in payload, ${disclosureBlobs.length} blob(s) presented\n`);

  const disclosures = decodeDisclosures(disclosureBlobs, payload._sd);

  for (const { claimName, claimValue, digestMatched } of disclosures) {
    const mark = digestMatched ? "✓" : "✗ DIGEST MISMATCH";
    console.log(`  ${mark}  ${claimName}: ${JSON.stringify(claimValue)}`);
  }

  const undisclosedCount = payload._sd.length - disclosures.filter((d) => d.digestMatched).length;
  if (undisclosedCount > 0) {
    console.log(`\n  (${undisclosedCount} digest(s) in _sd have no matching disclosure — withheld by holder)`);
  }

  // ── 4. Full decoded payload ─────────────────────────────────────────────────
  console.log("\n── Full JWT payload ───────────────────────────────────────────");
  console.log(JSON.stringify(payload, null, 2));
}

main().catch((err) => {
  console.error("\n✗", err instanceof Error ? err.message : err);
  process.exit(1);
});
