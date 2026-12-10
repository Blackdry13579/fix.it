import { createHash, createPublicKey } from 'node:crypto';
import jwt, { type JwtPayload } from 'jsonwebtoken';
import { env } from '../../config/env.js';
import { ApiError } from '../../core/errors.js';

export type OAuthProvider = 'google' | 'apple';
export type OAuthIdentity = { subject: string; expiresAt: Date; email?: string; name?: string };

type ProviderKeys = { keys: Array<import('node:crypto').JsonWebKey & { kid?: string; alg?: string; use?: string }> };
const urls: Record<OAuthProvider, string> = {
  google: 'https://www.googleapis.com/oauth2/v3/certs',
  apple: 'https://appleid.apple.com/auth/keys',
};

/** Les clés viennent uniquement des URL officielles fixes, jamais du JWT. */
export async function verifyOAuthToken(provider: OAuthProvider, token: string, nonce: string): Promise<OAuthIdentity> {
  const audience = provider === 'google' ? env.GOOGLE_CLIENT_ID : env.APPLE_CLIENT_ID;
  if (!audience) throw new ApiError(503, 'OAUTH_UNAVAILABLE', `Connexion ${provider} non configurée.`);
  const invalid = () => new ApiError(401, 'INVALID_OAUTH_TOKEN', 'Connexion impossible. Veuillez réessayer.');
  const decoded = jwt.decode(token, { complete: true });
  if (!decoded || decoded.header.alg !== 'RS256' || !decoded.header.kid) throw invalid();
  let keys: ProviderKeys;
  try {
    const response = await fetch(urls[provider], { signal: AbortSignal.timeout(5000) });
    if (!response.ok) throw new Error('Key service unavailable');
    keys = await response.json() as ProviderKeys;
  } catch {
    throw new ApiError(503, 'OAUTH_UNAVAILABLE', 'Le service de connexion est temporairement indisponible.');
  }
  const jwk = keys.keys?.find((key) => key.kid === decoded.header.kid && key.kty === 'RSA' && (!key.alg || key.alg === 'RS256') && (!key.use || key.use === 'sig'));
  if (!jwk) throw invalid();
  let claims: JwtPayload;
  try {
    const key = createPublicKey({ key: jwk as import('node:crypto').JsonWebKey, format: 'jwk' });
    claims = jwt.verify(token, key, {
      algorithms: ['RS256'], audience,
      issuer: provider === 'google' ? ['https://accounts.google.com', 'accounts.google.com'] : 'https://appleid.apple.com',
    }) as JwtPayload;
  } catch { throw invalid(); }
  if (typeof claims.exp !== 'number' || typeof claims.sub !== 'string' || !claims.sub || claims.sub.length > 255) throw invalid();
  if (claims.nonce !== createHash('sha256').update(nonce).digest('hex')) throw invalid();
  const email = typeof claims.email === 'string' ? claims.email.trim().toLowerCase() : undefined;
  if (email && (email.length > 254 || !/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(email) || ![true, 'true'].includes(claims.email_verified))) throw invalid();
  return { subject: claims.sub, expiresAt: new Date(claims.exp * 1000), email, name: typeof claims.name === 'string' ? claims.name : undefined };
}
