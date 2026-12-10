import request from 'supertest';
import { afterAll, afterEach, beforeAll, describe, expect, it } from 'vitest';
import { createApp } from '../src/app.js';
import { User } from '../src/features/auth/user.model.js';
import { Category } from '../src/features/categories/category.model.js';
import { Place } from '../src/features/places/place.model.js';
import { clearTestDb, closeTestDb, connectTestDb, createUser, signAccess } from './helpers/db.js';

let app;

beforeAll(async () => {
  await connectTestDb();
  await Promise.all([Category.init(), Place.init()]);
  app = createApp();
});

afterEach(async () => {
  await clearTestDb();
});

afterAll(async () => {
  await closeTestDb();
});

const bearer = (user) => ({ Authorization: `Bearer ${signAccess(user.id)}` });

async function makeReporter() {
  return createUser({
    name: 'Aminata Ouédraogo',
    email: 'aminata@campus.bf',
    password: 'motdepasse',
  });
}

describe('Intégration de l’app Express', () => {
  it('expose la santé à la racine et sous /api/v1', async () => {
    for (const path of ['/health', '/api/v1/health']) {
      const res = await request(app).get(path);
      expect(res.status).toBe(200);
      expect(res.body).toEqual({ data: { status: 'ok' } });
    }
  });

  it('montre les catégories sous la forme { data: [...] }', async () => {
    const reporter = await makeReporter();
    await Category.create({ name: 'Électricité', icon: 'zap', art: 'electricity' });

    const res = await request(app).get('/api/v1/categories').set(bearer(reporter));
    expect(res.status).toBe(200);
    expect(Array.isArray(res.body.data)).toBe(true);
    expect(res.body.data).toEqual([
      expect.objectContaining({ name: 'Électricité', categoryArt: 'electricity' }),
    ]);
  });

  it('expose les en-têtes de pagination au navigateur', async () => {
    const reporter = await makeReporter();
    const res = await request(app).get('/api/v1/categories').set(bearer(reporter)).set('Origin', 'http://localhost:8080');
    expect(res.status).toBe(200);
    expect(res.headers['access-control-expose-headers']).toContain('X-Page');
    expect(res.headers['access-control-expose-headers']).toContain('X-Total-Count');
    expect(res.headers['x-page']).toBe('1');
  });

  it('protège les tickets : 401 sans jeton au format d’erreur standard', async () => {
    const res = await request(app).get('/api/v1/tickets');
    expect(res.status).toBe(401);
    expect(res.body).toEqual({
      error: { code: 'UNAUTHORIZED', message: expect.any(String), details: {} },
    });
  });

  it('rend un bâtiment géolocalisé et sa salle visibles au demandeur', async () => {
    const manager = await createUser({ name: 'Responsable Test', email: 'manager-test@example.org', password: 'motdepasse', role: 'manager' });
    const reporter = await makeReporter();
    const created = await request(app).post('/api/v1/places').set(bearer(manager))
      .send({ name: 'Bâtiment test', kind: 'Bâtiment', latitude: 12.3714, longitude: -1.5197 });
    expect(created.status).toBe(201);
    const room = await request(app).post(`/api/v1/places/${created.body.data.id}/rooms`).set(bearer(manager))
      .send({ name: 'Salle test', kind: 'Salle de cours' });
    expect(room.status).toBe(201);
    const list = await request(app).get('/api/v1/places').set(bearer(reporter));
    expect(list.body.data[0]).toMatchObject({ name: 'Bâtiment test', latitude: 12.3714, longitude: -1.5197, rooms: [expect.objectContaining({ name: 'Salle test' })] });
    const nearest = await request(app).get('/api/v1/places/nearest?lat=12.3715&lng=-1.5196').set(bearer(reporter));
    expect(nearest.status).toBe(200);
    expect(nearest.body.data.name).toBe('Bâtiment test');
  });

  it('atteint /places/nearest (alias lat/lng, pas une 404 de route)', async () => {
    const reporter = await makeReporter();
    await Place.create({
      name: 'Bloc A', kind: 'Bâtiment', latitude: 12.3714, longitude: -1.5197,
    });

    const res = await request(app)
      .get('/api/v1/places/nearest?lat=12.3715&lng=-1.5196')
      .set(bearer(reporter));

    // Une donnée est semée : la route doit répondre 200 (une 404 ici viendrait
    // d’un routeur non monté et porterait le message « Route introuvable. »).
    expect(res.status).toBe(200);
    expect(res.body.data).toMatchObject({ name: 'Bloc A' });
  });

  it('laisse un demandeur modifier son propre profil via PATCH /users/me', async () => {
    const reporter = await makeReporter();

    const res = await request(app)
      .patch('/api/v1/users/me')
      .set(bearer(reporter))
      .send({ name: 'Nouveau Nom' });

    expect(res.status).toBe(200);
    expect(res.body.data).toMatchObject({ name: 'Nouveau Nom', role: 'reporter' });
    expect((await User.findById(reporter.id)).name).toBe('Nouveau Nom');
  });

  it('réserve la liste /users aux responsables (403 pour un demandeur)', async () => {
    const reporter = await makeReporter();

    const res = await request(app).get('/api/v1/users').set(bearer(reporter));
    expect(res.status).toBe(403);
    expect(res.body).toEqual({
      error: { code: 'FORBIDDEN', message: expect.any(String), details: {} },
    });
  });

  it('coexistence des deux routeurs users : le responsable peut lister les utilisateurs', async () => {
    const reporter = await makeReporter();
    const manager = await createUser({
      name: 'Salif Traoré',
      email: 'salif@campus.bf',
      password: 'motdepasse',
      role: 'manager',
    });

    const list = await request(app).get('/api/v1/users').set(bearer(manager));
    expect(list.status).toBe(200);
    expect(list.body.data).toEqual([
      expect.objectContaining({ id: reporter.id, role: 'reporter' }),
    ]);

    const profile = await request(app)
      .patch('/api/v1/users/me')
      .set(bearer(manager))
      .send({ name: 'Salif Traoré Manager' });
    expect(profile.status).toBe(200);
    expect(profile.body.data.name).toBe('Salif Traoré Manager');
  });
});
