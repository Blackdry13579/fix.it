import express from 'express';
import request from 'supertest';
import { afterAll, afterEach, beforeAll, beforeEach, describe, expect, it } from 'vitest';
import { errorHandler } from '../src/core/errorHandler.js';
import { Category } from '../src/features/categories/category.model.js';
import { Place } from '../src/features/places/place.model.js';
import { statsRouter } from '../src/features/stats/stats.routes.js';
import Ticket from '../src/features/tickets/ticket.model.js';
import { clearTestDb, closeTestDb, connectTestDb, createUser, signAccess } from './helpers/db.js';

const DAY_MS = 24 * 60 * 60 * 1000;
const HOUR_MS = 60 * 60 * 1000;
const now = Date.now();

let app;
let manager;
let reporter;
let managerHeaders;
let reporterHeaders;

beforeAll(async () => {
  await connectTestDb();
  await Promise.all([Category.init(), Place.init(), Ticket.init()]);

  app = express();
  app.use(express.json());
  app.use('/api/v1/stats', statsRouter);
  app.use(errorHandler);
});

// clearTestDb vide aussi les users : les jetons doivent être recréés à chaque test.
beforeEach(async () => {
  manager = await createUser({ name: 'Responsable', email: 'manager@campus.bf', password: 'motdepasse', role: 'manager' });
  reporter = await createUser({ name: 'Demandeur', email: 'reporter@campus.bf', password: 'motdepasse' });
  managerHeaders = { Authorization: `Bearer ${signAccess(manager.id)}` };
  reporterHeaders = { Authorization: `Bearer ${signAccess(reporter.id)}` };
});

afterEach(async () => {
  await clearTestDb();
});

afterAll(async () => {
  await closeTestDb();
});

function expectError(res, status, code) {
  expect(res.status).toBe(status);
  expect(res.body).toEqual({
    error: { code, message: expect.any(String), details: expect.any(Object) },
  });
}

async function seedRefs() {
  const electricite = await Category.create({ name: 'Électricité', icon: 'zap' });
  const plomberie = await Category.create({ name: 'Plomberie', icon: 'drop' });
  const blocA = await Place.create({ name: 'Bloc A', kind: 'Bâtiment' });
  const blocB = await Place.create({ name: 'Bloc B', kind: 'Bâtiment' });
  return { electricite, plomberie, blocA, blocB };
}

async function seedTicket(refs, { place = refs.blocA, category = refs.electricite, ageDays = 1, status = 'new', durationMinutes = null } = {}) {
  const createdAt = new Date(now - ageDays * DAY_MS);
  return Ticket.create({
    title: `Panne ${ageDays}`,
    category: category._id,
    place: place._id,
    reporter: reporter._id,
    status,
    createdAt,
    closedAt: durationMinutes === null ? null : new Date(createdAt.getTime() + durationMinutes * 60000),
  });
}

describe('Statistiques', () => {
  it('refuse l’accès sans jeton et aux non-responsables', async () => {
    expectError(await request(app).get('/api/v1/stats'), 401, 'UNAUTHORIZED');
    expectError(await request(app).get('/api/v1/stats').set(reporterHeaders), 403, 'FORBIDDEN');
    const technician = await createUser({ name: 'Technicien', email: 'tech@campus.bf', password: 'motdepasse', role: 'technician' });
    expectError(await request(app).get('/api/v1/stats').set('Authorization', `Bearer ${signAccess(technician.id)}`), 403, 'FORBIDDEN');
  });

  it('répond aux responsables avec days=7 par défaut et des compteurs vides', async () => {
    const res = await request(app).get('/api/v1/stats').set(managerHeaders);
    expect(res.status).toBe(200);
    expect(res.body.data).toEqual({
      days: 7,
      total: 0,
      resolutionRate: 0,
      averageResolutionHours: 0,
      byPlace: {},
      byCategory: {},
    });
  });

  it('prend en charge days=30 (et borne les valeurs hors 1–365)', async () => {
    const refs = await seedRefs();
    await seedTicket(refs, { ageDays: 3 });
    await seedTicket(refs, { ageDays: 20 });

    const week = await request(app).get('/api/v1/stats?days=7').set(managerHeaders);
    expect(week.status).toBe(200);
    expect(week.body.data.days).toBe(7);
    expect(week.body.data.total).toBe(1);

    const month = await request(app).get('/api/v1/stats?days=30').set(managerHeaders);
    expect(month.status).toBe(200);
    expect(month.body.data.days).toBe(30);
    expect(month.body.data.total).toBe(2);

    const huge = await request(app).get('/api/v1/stats?days=999').set(managerHeaders);
    expect(huge.status).toBe(200);
    expect(huge.body.data.days).toBe(365);

    const zero = await request(app).get('/api/v1/stats?days=0').set(managerHeaders);
    expect(zero.body.data.days).toBe(1);
  });

  it('rejette les paramètres days non entiers au lieu de les convertir partiellement', async () => {
    for (const days of ['abc', '3jours', '1.5']) {
      const res = await request(app).get(`/api/v1/stats?days=${days}`).set(managerHeaders);
      expect(res.status).toBe(422);
      expect(res.body.error.code).toBe('VALIDATION_ERROR');
    }
  });

  it('calcule exactement le taux et la moyenne sur les tickets clôturés de la période', async () => {
    const refs = await seedRefs();
    await seedTicket(refs, { ageDays: 1, status: 'closed', durationMinutes: 120 });
    await seedTicket(refs, { ageDays: 2, status: 'closed', durationMinutes: 180 });
    await seedTicket(refs, { ageDays: 3, status: 'in_progress' });
    await seedTicket(refs, { ageDays: 4, status: 'closed', durationMinutes: null });
    await seedTicket(refs, { ageDays: 40, status: 'closed', durationMinutes: 60 });

    const res = await request(app).get('/api/v1/stats').set(managerHeaders);
    expect(res.status).toBe(200);
    expect(res.body.data.total).toBe(4); // le ticket de 40 jours est exclu
    expect(res.body.data.resolutionRate).toBe(50); // 2 clôturés sur 4
    expect(res.body.data.averageResolutionHours).toBe(2.5); // (2 h + 3 h) / 2
  });

  it('clés byPlace/byCategory basées sur les noms, avec 0 pour un lieu sans ticket', async () => {
    const refs = await seedRefs();
    await seedTicket(refs, { place: refs.blocA, category: refs.electricite });
    await seedTicket(refs, { place: refs.blocA, category: refs.electricite });

    const res = await request(app).get('/api/v1/stats').set(managerHeaders);
    expect(res.status).toBe(200);
    expect(res.body.data.byPlace).toEqual({ 'Bloc A': 2, 'Bloc B': 0 });
    expect(res.body.data.byCategory).toEqual({ Électricité: 2 });
    expect(res.body.data.byCategory[String(refs.electricite._id)]).toBeUndefined();
    expect(res.body.data.byPlace[String(refs.blocA._id)]).toBeUndefined();
  });
  it('filtre les bornes UTC [début, fin), les statuts et l’équipe sur la même période', async () => {
    const refs = await seedRefs();
    const tech = await createUser({name:'Tech Test',email:'period-tech@example.test',password:'motdepasse',role:'technician'});
    const before = await seedTicket(refs, {ageDays: 9});
    const inside = await seedTicket(refs, {ageDays: 3, status:'in_progress'});
    const boundary = await seedTicket(refs, {ageDays: 1, status:'closed', durationMinutes: 60});
    before.createdAt = new Date('2026-01-01T00:00:00Z'); await before.save();
    inside.createdAt = new Date('2026-01-02T00:00:00Z'); inside.technician = tech._id; await inside.save();
    boundary.createdAt = new Date('2026-01-03T00:00:00Z'); boundary.technician = tech._id; await boundary.save();
    const response = await request(app).get('/api/v1/stats').query({from:'2026-01-02T00:00:00.000Z',to:'2026-01-03T00:00:00.000Z'}).set(managerHeaders);
    expect(response.status).toBe(200);
    expect(response.body.data.total).toBe(1);
    expect(response.body.data.statusCounts).toMatchObject({fresh:0,active:1,closed:0});
    expect(response.body.data.team).toEqual([{id:tech.id,name:'Tech Test',active:1,closed:0}]);
    const all = await request(app).get('/api/v1/stats?all=true').set(managerHeaders);
    expect(all.body.data.total).toBe(3);
    expect(all.body.data.team[0]).toMatchObject({active:1,closed:1});
  });
  it('rejette des plages incomplètes, inversées ou contradictoires', async () => {
    for (const query of [
      {from:'2026-01-01T00:00:00.000Z'},
      {from:'2026-02-01T00:00:00.000Z',to:'2026-01-01T00:00:00.000Z'},
      {from:'2026-01-01T00:00:00.000Z',to:'2026-02-01T00:00:00.000Z',all:'true'},
      {from:'2026-01-01',to:'2026-02-01'},
    ]) expect((await request(app).get('/api/v1/stats').query(query).set(managerHeaders)).status).toBe(422);
  });

});
