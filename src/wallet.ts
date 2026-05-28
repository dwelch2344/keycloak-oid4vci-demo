import * as jose from "jose";
import { createHash, randomBytes } from "node:crypto";

export interface WalletKeyPair {
  privateKey: jose.KeyLike;
  publicJwk: jose.JWK;
}

export function generatePkce(): { codeVerifier: string; codeChallenge: string } {
  const codeVerifier = randomBytes(48).toString("base64url");
  const codeChallenge = createHash("sha256").update(codeVerifier).digest("base64url");
  return { codeVerifier, codeChallenge };
}

export async function generateWalletKeyPair(): Promise<WalletKeyPair> {
  const { privateKey, publicKey } = await jose.generateKeyPair("ES256");
  const publicJwk = await jose.exportJWK(publicKey);
  return { privateKey, publicJwk };
}

export async function buildKeyProof(
  issuerUrl: string,
  { privateKey, publicJwk }: WalletKeyPair,
  cNonce: string,
): Promise<string> {
  return new jose.SignJWT({ nonce: cNonce })
    .setProtectedHeader({ alg: "ES256", typ: "openid4vci-proof+jwt", jwk: publicJwk })
    .setIssuedAt()
    .setAudience(issuerUrl)
    .sign(privateKey);
}
