import jwt from 'jsonwebtoken';
import request from 'supertest';
import { afterAll, afterEach, beforeAll, describe, expect, it } from 'vitest';
import { createApp } from '../src/app.js';
import { env } from '../src/config/env.js';
import { User } from '../src/features/auth/user.model.js';
import { Notification, createNotification } from '../src/features/notifications/notification.model.js';
import { clearTestDb, closeTestDb, connectTestDb, createUser, signAccess } from './helpers/db.js';

let app;

beforeAll(async () => {
  await connectTestDb();
  app = createApp();
});

afterEach(async () => {
  await clearTestDb();
});

afterAll(async () => {
  await closeTestDb();
});

function expectError(res, status, code) {
  expect(res.status).toBe(status);
  expect(res.body).toEqual({ error: { code, message: expect.any(String), details: {} } });
}

const bearer = (token) => ({ Authorization: `Bearer ${token}` });

describe('Préférence des notifications dans l’application', () => {
  it('isole les comptes, persiste les choix des trois rôles et filtre les nouvelles notifications', async () => {
    const users = await Promise.all(['reporter', 'technician', 'manager'].map((role) =>
      createUser({ name: `Compte ${role}`, email: `${role}@campus.bf`, password: 'motdepasse', role }),
    ));
    for (const user of users) {
      const headers = bearer(signAccess(user.id));
      expect((await request(app).get('/api/v1/users/me/notifications').set(headers)).body.data.enabled).toBe(true);
      expect((await request(app).patch('/api/v1/users/me/notifications').set(headers).send({ enabled: false })).body.data.enabled).toBe(false);
      expect((await request(app).get('/api/v1/users/me/notifications').set(headers)).body.data.enabled).toBe(false);
      await createNotification({ userId: user.id, text: 'Test', icon: 'bell' });
      expect(await Notification.countDocuments({ user: user.id })).toBe(0);
    }
    const headers = bearer(signAccess(users[0].id));
    expect((await request(app).patch('/api/v1/users/me/notifications').set(headers).send({ enabled: 'true' })).status).toBe(422);
    expect((await request(app).patch('/api/v1/users/me/notifications').set(headers).send({ enabled: true })).body.data.enabled).toBe(true);
    await createNotification({ userId: users[0].id, text: 'Test', icon: 'bell' });
    expect(await Notification.countDocuments({ user: users[0].id })).toBe(1);
    expect((await request(app).get('/api/v1/users/me/notifications').set(bearer(signAccess(users[1].id)))).body.data.enabled).toBe(false);
    expect((await request(app).get('/api/v1/users/me/notifications')).status).toBe(401);
  });
});

describe('POST /api/v1/auth/register', () => {
  it('impose reporter, normalise l’e-mail et délivre des jetons valides', async () => {
    const res = await request(app).post('/api/v1/auth/register').send({
      name: 'Aminata Ouédraogo',
      email: ' Aminata.Ouedraogo@Campus.BF ',
      password: 'motdepasse',
      role: 'manager', // doit être ignoré
    });

    expect(res.status).toBe(201);
    const { user, accessToken, refreshToken } = res.body.data;
    expect(user).toMatchObject({
      name: 'Aminata Ouédraogo',
      email: 'aminata.ouedraogo@campus.bf',
      role: 'reporter',
      specialties: [],
    });
    expect(user.since).toMatch(/^[a-zéû.]+ \d{4}$/);
    expect(JSON.stringify(res.body)).not.toContain('passwordHash');
    expect(JSON.stringify(res.body)).not.toContain('refreshTokens');

    const access = jwt.verify(accessToken, env.JWT_ACCESS_SECRET);
    expect(access.sub).toBe(user.id);
    expect(access.role).toBeUndefined();
    expect(access.email).toBeUndefined();
    const refresh = jwt.verify(refreshToken, env.JWT_REFRESH_SECRET);
    expect(refresh.sub).toBe(user.id);

    // Le hash du refresh n'est jamais renvoyé, mais est bien stocké en DB.
    const stored = await User.findById(user.id);
    expect(stored.role).toBe('reporter');
    expect(stored.refreshTokens).toHaveLength(1);
    expect(stored.refreshTokens[0].hash).not.toBe(refreshToken);
    expect(stored.refreshTokens[0].expiresAt).toBeInstanceOf(Date);
  });

  it('renvoie 422 avec un détail par champ invalide', async () => {
    const res = await request(app)
      .post('/api/v1/auth/register')
      .send({ name: 'ab', email: 'pas-un-email', password: 'court' });

    expect(res.status).toBe(422);
    expect(res.body.error.code).toBe('VALIDATION_ERROR');
    expect(res.body.error.message).toBe('Données invalides.');
    expect(res.body.error.details.name).toEqual(['Entrez votre nom complet.']);
    expect(res.body.error.details.email).toEqual(['Entrez une adresse e-mail valide.']);
    expect(res.body.error.details.password).toEqual(['8 caractères au minimum.']);
  });

  it('refuse un e-mail déjà pris (409 EMAIL_TAKEN)', async () => {
    await request(app)
      .post('/api/v1/auth/register')
      .send({ name: 'Paul Zongo', email: 'paul@campus.bf', password: 'motdepasse' });
    const res = await request(app)
      .post('/api/v1/auth/register')
      .send({ name: 'Autre Paul', email: 'PAUL@campus.bf', password: 'motdepasse' });

    expectError(res, 409, 'EMAIL_TAKEN');
    expect(res.body.error.message).toBe('Cet e-mail a déjà un compte.');
  });
});

describe('POST /api/v1/auth/login', () => {
  it('connecte un utilisateur existant', async () => {
    await createUser({ name: 'Paul Zongo', email: 'paul.zongo@campus.bf', password: 'motdepasse' });
    const res = await request(app)
      .post('/api/v1/auth/login')
      .send({ email: ' PAUL.ZONGO@campus.bf ', password: 'motdepasse' });

    expect(res.status).toBe(200);
    expect(res.body.data.user).toMatchObject({ email: 'paul.zongo@campus.bf', role: 'reporter' });
    expect(res.body.data.accessToken).toEqual(expect.any(String));
    expect(res.body.data.refreshToken).toEqual(expect.any(String));
    expect(jwt.verify(res.body.data.accessToken, env.JWT_ACCESS_SECRET).sub).toBe(res.body.data.user.id);
  });

  it('donne exactement la même erreur pour e-mail inconnu et mauvais mot de passe', async () => {
    await createUser({ name: 'Paul Zongo', email: 'paul.zongo@campus.bf', password: 'motdepasse' });

    const unknown = await request(app)
      .post('/api/v1/auth/login')
      .send({ email: 'inconnu@campus.bf', password: 'motdepasse' });
    const wrong = await request(app)
      .post('/api/v1/auth/login')
      .send({ email: 'paul.zongo@campus.bf', password: 'mauvaismotdepasse' });

    for (const res of [unknown, wrong]) {
      expectError(res, 401, 'INVALID_CREDENTIALS');
      expect(res.body.error.message).toBe('E-mail ou mot de passe incorrect.');
    }
    expect(unknown.body).toEqual(wrong.body);
  });
});

describe('POST /api/v1/auth/refresh et /logout', () => {
  it('tourne le jeton, refuse l’ancien et révoque le nouveau à la déconnexion', async () => {
    const registered = await request(app)
      .post('/api/v1/auth/register')
      .send({ name: 'Awa Kaboré', email: 'awa@campus.bf', password: 'motdepasse' });
    const first = registered.body.data.refreshToken;

    const rotated = await request(app).post('/api/v1/auth/refresh').send({ refreshToken: first });
    expect(rotated.status).toBe(200);
    expect(rotated.body.data.refreshToken).not.toBe(first);
    expect(rotated.body.data.accessToken).toEqual(expect.any(String));
    expect(jwt.verify(rotated.body.data.accessToken, env.JWT_ACCESS_SECRET).sub).toBe(registered.body.data.user.id);

    expectError(await request(app).post('/api/v1/auth/refresh').send({ refreshToken: first }), 401, 'UNAUTHORIZED');

    const second = rotated.body.data.refreshToken;
    const rotatedAgain = await request(app).post('/api/v1/auth/refresh').send({ refreshToken: second });
    expect(rotatedAgain.status).toBe(200);
    expect(rotatedAgain.body.data.refreshToken).not.toBe(second);

    const latest = rotatedAgain.body.data.refreshToken;
    const logout = await request(app).post('/api/v1/auth/logout').send({ refreshToken: latest });
    expect(logout.status).toBe(204);
    expect(logout.text).toBe('');
    expectError(await request(app).post('/api/v1/auth/refresh').send({ refreshToken: latest }), 401, 'UNAUTHORIZED');

    // Tolérance : jeton inconnu ou invalide → toujours 204.
    expect((await request(app).post('/api/v1/auth/logout').send({ refreshToken: 'jeton-inconnu' })).status).toBe(204);
    expect((await request(app).post('/api/v1/auth/logout').send({})).status).toBe(204);
  });
});

describe('GET /api/v1/auth/me', () => {
  it('refuse un appel sans jeton', async () => {
    expectError(await request(app).get('/api/v1/auth/me'), 401, 'UNAUTHORIZED');
  });

  it('utilise l’identité de la DB même si le JWT contient un faux rôle', async () => {
    const user = await createUser({ name: 'Kevin Tapsoba', email: 'kevin@campus.bf', password: 'motdepasse' });
    const forged = jwt.sign(
      { sub: String(user._id), role: 'manager', email: 'usurpation@campus.bf' },
      env.JWT_ACCESS_SECRET,
      { expiresIn: '15m' },
    );

    const res = await request(app).get('/api/v1/auth/me').set(bearer(forged));
    expect(res.status).toBe(200);
    expect(res.body.data).toEqual({
      id: String(user._id),
      name: 'Kevin Tapsoba',
      email: 'kevin@campus.bf',
      role: 'reporter',
      specialties: [],
      since: expect.stringMatching(/^[a-zéû.]+ \d{4}$/),
    });

    const normal = await request(app).get('/api/v1/auth/me').set(bearer(signAccess(user.id)));
    expect(normal.body.data.email).toBe('kevin@campus.bf');
  });
});

describe('PATCH /api/v1/users/me', () => {
  it('vérifie le mot de passe actuel avant toute modification et met à jour le hash', async () => {
    const user = await createUser({ name: 'Aminata Ouédraogo', email: 'profil@campus.bf', password: 'motdepasse' });
    const headers = bearer(signAccess(user.id));
    const incorrect = await request(app).patch('/api/v1/users/me').set(headers)
      .send({ name: 'Nouveau Nom', currentPassword: 'incorrect', newPassword: 'nouveaumotdepasse' });
    expect(incorrect.status).toBe(422);
    expect((await User.findById(user.id)).name).toBe('Aminata Ouédraogo');
    const missing = await request(app).patch('/api/v1/users/me').set(headers).send({ newPassword: 'nouveaumotdepasse' });
    expect(missing.status).toBe(422);
    const ok = await request(app).patch('/api/v1/users/me').set(headers)
      .send({ name: 'Nouveau Nom', currentPassword: 'motdepasse', newPassword: 'nouveaumotdepasse' });
    expect(ok.status).toBe(200);
    expect(ok.body.data).not.toHaveProperty('passwordHash');
    expect((await request(app).post('/api/v1/auth/login').send({ email: user.email, password: 'motdepasse' })).status).toBe(401);
    expect((await request(app).post('/api/v1/auth/login').send({ email: user.email, password: 'nouveaumotdepasse' })).status).toBe(200);
  });

  it('laisse un demandeur modifier son profil et normalise l’e-mail', async () => {
    const user = await createUser({ name: 'Aminata Ouédraogo', email: 'aminata@campus.bf', password: 'motdepasse' });
    const res = await request(app)
      .patch('/api/v1/users/me')
      .set(bearer(signAccess(user.id)))
      .send({ name: 'Aminata O.', email: ' NOUVELLE@campus.bf ' });

    expect(res.status).toBe(200);
    expect(res.body.data).toMatchObject({ name: 'Aminata O.', email: 'nouvelle@campus.bf', role: 'reporter' });
    const stored = await User.findById(user.id);
    expect(stored.email).toBe('nouvelle@campus.bf');
  });

  it('interdit la modification à un technicien (403 FORBIDDEN)', async () => {
    const tech = await createUser({
      name: 'Issouf Kaboré',
      email: 'issouf@campus.bf',
      password: 'motdepasse',
      role: 'technician',
      specialties: ['Électricité'],
    });
    const res = await request(app)
      .patch('/api/v1/users/me')
      .set(bearer(signAccess(tech.id)))
      .send({ name: 'Issouf K.' });

    expectError(res, 403, 'FORBIDDEN');
  });

  it('autorise un responsable et refuse un e-mail déjà pris (409 EMAIL_TAKEN)', async () => {
    const manager = await createUser({ name: 'Salif Traoré', email: 'salif@campus.bf', password: 'motdepasse', role: 'manager' });
    const other = await createUser({ name: 'Paul Zongo', email: 'paul@campus.bf', password: 'motdepasse' });

    const ok = await request(app)
      .patch('/api/v1/users/me')
      .set(bearer(signAccess(manager.id)))
      .send({ name: 'Dr Salif Traoré' });
    expect(ok.status).toBe(200);
    expect(ok.body.data.name).toBe('Dr Salif Traoré');

    const conflict = await request(app)
      .patch('/api/v1/users/me')
      .set(bearer(signAccess(manager.id)))
      .send({ email: other.email });
    expectError(conflict, 409, 'EMAIL_TAKEN');
  });
});

describe('Health', () => {
  it('répond 200 à la racine et sous /api/v1', async () => {
    for (const path of ['/health', '/api/v1/health']) {
      const res = await request(app).get(path);
      expect(res.status).toBe(200);
      expect(res.body).toEqual({ data: { status: 'ok' } });
    }
  });
});
