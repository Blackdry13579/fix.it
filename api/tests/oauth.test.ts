import { createHash, generateKeyPairSync } from 'node:crypto';
import jwt from 'jsonwebtoken';
import request from 'supertest';
import { afterAll, afterEach, beforeAll, describe, expect, it, vi } from 'vitest';
import { createApp } from '../src/app.js';
import { env } from '../src/config/env.js';
import { User } from '../src/features/auth/user.model.js';
import { clearTestDb, closeTestDb, connectTestDb, createUser } from './helpers/db.js';

const { privateKey, publicKey } = generateKeyPairSync('rsa', { modulusLength: 2048 });
const jwk = { ...publicKey.export({ format: 'jwk' }), kid: 'test-key', use: 'sig', alg: 'RS256' };
const nonce = 'c'.repeat(64);
const nonceHash = createHash('sha256').update(nonce).digest('hex');
const app = createApp();

function token(provider: 'google' | 'apple', overrides: Record<string, unknown> = {}) {
  return jwt.sign({
    sub: `${provider}-subject`, email: `${provider}@campus.bf`, email_verified: true,
    name: 'Aminata Test', nonce: nonceHash, ...Object.fromEntries(Object.entries(overrides).filter(([key]) => key !== 'aud')),
  }, privateKey, {
    algorithm: 'RS256', keyid: 'test-key', expiresIn: '5m',
    issuer: provider === 'google' ? 'https://accounts.google.com' : 'https://appleid.apple.com',
    audience: typeof overrides.aud === 'string' ? overrides.aud : (provider === 'google' ? 'google-client' : 'apple-client'),
  });
}

beforeAll(async () => {
  env.GOOGLE_CLIENT_ID = 'google-client';
  env.APPLE_CLIENT_ID = 'apple-client';
  env.APPLE_ANDROID_PACKAGE = 'com.example.fixit_app';
  vi.stubGlobal('fetch', vi.fn(async () => ({ ok: true, json: async () => ({ keys: [jwk] }) })));
  await connectTestDb();
});
afterEach(async () => clearTestDb());
afterAll(async () => { vi.unstubAllGlobals(); await closeTestDb(); });

describe('Connexion avec compte externe', () => {
  it.each(['google', 'apple'] as const)('crée un demandeur %s et retrouve le compte lié', async (provider) => {
    const idToken = token(provider);
    const missingTerms = await request(app).post(`/api/v1/auth/oauth/${provider}`).send({ idToken, nonce });
    expect(missingTerms.status).toBe(422);
    expect(missingTerms.body.error.code).toBe('TERMS_REQUIRED');
    const first = await request(app).post(`/api/v1/auth/oauth/${provider}`).send({ idToken, nonce, acceptedTerms: true, role: 'manager' });
    expect(first.status).toBe(200);
    expect(first.body.data.user.role).toBe('reporter');
    expect(first.body.data.accessToken).toBeTruthy();
    const replay = await request(app).post(`/api/v1/auth/oauth/${provider}`).send({ idToken, nonce });
    expect(replay.status).toBe(401);
    expect(replay.body.error.code).toBe('OAUTH_TOKEN_REPLAYED');
    const second = await request(app).post(`/api/v1/auth/oauth/${provider}`).send({ idToken: token(provider, { jti: 'new-token' }), nonce });
    expect(second.status).toBe(200);
    expect(second.body.data.user.id).toBe(first.body.data.user.id);
    expect(await User.countDocuments()).toBe(1);
  });
  it('un même jeton envoyé simultanément ne crée qu’une seule session', async () => {
    const idToken = token('google');
    const results = await Promise.all([0, 1].map(() => request(app).post('/api/v1/auth/oauth/google').send({ idToken, nonce, acceptedTerms: true })));
    expect(results.map((response) => response.status).sort()).toEqual([200, 401]);
    expect(await User.countDocuments()).toBe(1);
  });
  it('refuse de lier automatiquement un compte responsable qui a le même e-mail', async () => {
    const manager = await createUser({ name: 'Responsable', email: 'google@campus.bf', password: 'motdepasse', role: 'manager' });
    const res = await request(app).post('/api/v1/auth/oauth/google').send({ idToken: token('google'), nonce, acceptedTerms: true });
    expect(res.status).toBe(409);
    expect(res.body.error.code).toBe('EMAIL_TAKEN');
    expect((await User.findById(manager.id)).role).toBe('manager');
    expect(await User.countDocuments()).toBe(1);
  });
  it('refuse un nonce incorrect, un jeton non vérifié et un e-mail non vérifié', async () => {
    for (const [idToken, sentNonce] of [[token('google'), 'z'.repeat(64)], [token('google', { aud: 'autre' }), nonce], [token('google', { email_verified: false }), nonce]]) {
      const res = await request(app).post('/api/v1/auth/oauth/google').send({ idToken, nonce: sentNonce, acceptedTerms: true });
      expect(res.status).toBe(401);
    }
    expect(await User.countDocuments()).toBe(0);
  });
  it('redirige le retour Apple Android seulement vers le package configuré', async () => {
    const res = await request(app).post('/api/v1/auth/oauth/apple/callback').type('form').send({ state: 'un-etat', id_token: 'jeton', code: 'code' });
    expect(res.status).toBe(303);
    expect(res.headers.location).toContain('#Intent;package=com.example.fixit_app;scheme=signinwithapple;end');
    expect(res.headers['cache-control']).toBe('no-store');
    expect((await request(app).post('/api/v1/auth/oauth/apple/callback').type('form').send({ id_token: 'jeton' })).status).toBe(400);
  });
});
