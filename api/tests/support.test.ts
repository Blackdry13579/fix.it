import bcrypt from 'bcryptjs';
import express from 'express';
import mongoose from 'mongoose';
import request from 'supertest';
import { afterAll, afterEach, beforeAll, describe, expect, it } from 'vitest';
import { ApiError } from '../src/core/errors.js';
import { errorHandler } from '../src/core/errorHandler.js';
import { Category } from '../src/features/categories/category.model.js';
import { categoriesRouter } from '../src/features/categories/categories.routes.js';
import { Notification, createNotification } from '../src/features/notifications/notification.model.js';
import { notificationsRouter } from '../src/features/notifications/notifications.routes.js';
import { Place } from '../src/features/places/place.model.js';
import { placesRouter } from '../src/features/places/places.routes.js';
import Ticket from '../src/features/tickets/ticket.model.js';
import { techniciansRouter } from '../src/features/technicians/technicians.routes.js';
import { usersRouter } from '../src/features/users/users.routes.js';
import { User } from '../src/features/auth/user.model.js';
import { clearTestDb, closeTestDb, connectTestDb, createUser, signAccess } from './helpers/db.js';

let app;

beforeAll(async () => {
  await connectTestDb();
  await Promise.all([Place.init(), Category.init(), Notification.init(), Ticket.init()]);

  // Petite app locale : le test ne touche pas à src/app.js (intégration ultérieure).
  app = express();
  app.use(express.json());
  const api = express.Router();
  api.use('/places', placesRouter);
  api.use('/categories', categoriesRouter);
  api.use('/technicians', techniciansRouter);
  api.use('/users', usersRouter);
  api.use('/notifications', notificationsRouter);
  app.use('/api/v1', api);
  app.use((_req, _res, next) => next(new ApiError(404, 'NOT_FOUND', 'Route introuvable.')));
  app.use(errorHandler);
});

afterEach(async () => {
  await clearTestDb();
});

afterAll(async () => {
  await closeTestDb();
});

function expectError(res, status, code) {
  expect(res.status).toBe(status);
  expect(res.body).toEqual({ error: { code, message: expect.any(String), details: expect.any(Object) } });
  expect(res.body.error.code).toBe(code);
}

const bearer = (user) => ({ Authorization: `Bearer ${signAccess(user.id)}` });

async function makeUsers() {
  const reporter = await createUser({ name: 'Aminata Ouédraogo', email: 'aminata@campus.bf', password: 'motdepasse' });
  const manager = await createUser({ name: 'Salif Traoré', email: 'salif@campus.bf', password: 'motdepasse', role: 'manager' });
  return { reporter, manager, reporterHeaders: bearer(reporter), managerHeaders: bearer(manager) };
}

async function makeTicket({ reporter, technician, number, status = 'assigned' }) {
  const category = await Category.create({ name: `Catégorie ${number}`, icon: 'zap', art: 'electricity' });
  const place = await Place.create({ name: `Lieu ${number}`, kind: 'Bâtiment' });
  return Ticket.create({
    number,
    title: `Panne ${number}`,
    description: 'Description',
    category: category._id,
    place: place._id,
    room: 'Salle 1',
    priority: 'medium',
    status,
    reporter: reporter._id,
    technician: technician?._id ?? null,
    isPublic: true,
    hasPhoto: true,
    createdAt: new Date(Date.now() - number * 1000),
  });
}

describe('Places et catégories en lecture', () => {
  it('exige une session pour les ressources et les notifications', async () => {
    for (const path of ['/api/v1/places', '/api/v1/categories', '/api/v1/technicians', '/api/v1/users', '/api/v1/notifications']) {
      expectError(await request(app).get(path), 401, 'UNAUTHORIZED');
    }
    expectError(await request(app).post('/api/v1/notifications/read-all'), 401, 'UNAUTHORIZED');
  });

  it('renvoie 404 pour les identifiants de chemin mal formés, sans erreur interne', async () => {
    const { reporterHeaders, managerHeaders } = await makeUsers();
    const place = await Place.create({ name: 'Lieu A', kind: 'Bâtiment', rooms: [] });
    for (const [path, body] of [
      ['/api/v1/categories/incorrect', { name: 'Nom valide' }],
      ['/api/v1/places/incorrect', { name: 'Nom valide' }],
      [`/api/v1/places/${place.id}/rooms/incorrect`, { name: 'Nom valide' }],
    ] as const) {
      expectError(await request(app).patch(path).set(managerHeaders).send(body), 404, 'NOT_FOUND');
    }
    expectError(await request(app).get('/api/v1/technicians/incorrect').set(managerHeaders), 404, 'NOT_FOUND');
    expectError(await request(app).post('/api/v1/users/incorrect/role').set(managerHeaders).send({ role: 'reporter' }), 403, 'FORBIDDEN');
    const admin = await createUser({ name: 'Admin Test', email: 'admin-path@example.test', password: 'motdepasse', role: 'admin' });
    expectError(await request(app).post('/api/v1/users/incorrect/role').set(bearer(admin)).send({ role: 'reporter' }), 404, 'NOT_FOUND');
    expectError(await request(app).post('/api/v1/notifications/incorrect/read').set(reporterHeaders), 404, 'NOT_FOUND');
  });

  it('borne la liste des lieux à 50 éléments par défaut et permet de lire la suite', async () => {
    const { reporterHeaders } = await makeUsers();
    await Place.insertMany(Array.from({ length: 51 }, (_, i) => ({ name: `Lieu ${String(i).padStart(2, '0')}`, kind: 'Bâtiment' })));
    const first = await request(app).get('/api/v1/places').set(reporterHeaders);
    const second = await request(app).get('/api/v1/places?page=2').set(reporterHeaders);
    expect(first.status).toBe(200);
    expect(first.headers['x-total-count']).toBe('51');
    expect(first.body.data).toHaveLength(50);
    expect(second.body.data).toHaveLength(1);
    expect(second.headers['x-page']).toBe('2');
    expect(second.body.data[0].id).not.toBe(first.body.data[49].id);
  });

  it('pagine les listes, expose le total et rejette les paramètres invalides', async () => {
    const { reporter, reporterHeaders, managerHeaders } = await makeUsers();
    await Place.create([{ name: 'Lieu A', kind: 'Bâtiment' }, { name: 'Lieu B', kind: 'Bâtiment' }]);
    await Category.create([{ name: 'Cat A', icon: 'info', art: 'generic', order: 0 }, { name: 'Cat B', icon: 'info', art: 'generic', order: 1 }]);
    await createUser({ name: 'Tech 1', email: 't1@campus.bf', password: 'motdepasse', role: 'technician' });
    await createUser({ name: 'Tech 2', email: 't2@campus.bf', password: 'motdepasse', role: 'technician' });
    await Notification.create([{ user: reporter._id, text: 'A' }, { user: reporter._id, text: 'B' }]);
    const endpoints = [
      ['/api/v1/places', reporterHeaders, 2], ['/api/v1/categories', reporterHeaders, 2],
      ['/api/v1/notifications', reporterHeaders, 2], ['/api/v1/technicians', managerHeaders, 2],
      ['/api/v1/users', managerHeaders, 3],
    ] as const;
    for (const [path, headers, total] of endpoints) {
      const first = await request(app).get(`${path}?page=1&limit=1`).set(headers);
      const second = await request(app).get(`${path}?page=2&limit=1`).set(headers);
      expect(first.status).toBe(200);
      expect(second.status).toBe(200);
      expect(first.headers['x-total-count']).toBe(String(total));
      expect(second.headers['x-page']).toBe('2');
      expect(first.body.data).toHaveLength(1);
      expect(second.body.data).toHaveLength(1);
      expect(first.body.data[0].id).not.toBe(second.body.data[0].id);
      for (const invalid of ['page=0', 'page=abc', 'limit=101', 'limit=1.5']) {
        expectError(await request(app).get(`${path}?${invalid}`).set(headers), 422, 'VALIDATION_ERROR');
      }
    }
  });

  it('permet à un demandeur de lire les lieux triés et les catégories, « Autre » en dernier', async () => {
    const { reporterHeaders } = await makeUsers();
    await Place.create({
      name: 'Bloc B', kind: 'Bâtiment', latitude: 12.372, longitude: -1.521,
      rooms: [{ name: 'Salle 7', kind: 'Salle de cours' }],
    });
    await Place.create({ name: 'Bloc A', kind: 'Bâtiment', latitude: 12.371, longitude: -1.519 });
    await Category.create({ name: 'Électricité', icon: 'zap', art: 'electricity', order: 0 });
    await Category.create({ name: 'Autre', icon: 'info', art: 'generic', isOther: true, order: 1 });

    const places = await request(app).get('/api/v1/places').set(reporterHeaders);
    expect(places.status).toBe(200);
    expect(places.body.data.map((p) => p.name)).toEqual(['Bloc A', 'Bloc B']);
    expect(places.body.data[1].rooms[0]).toMatchObject({ name: 'Salle 7', kind: 'Salle de cours' });
    expect(places.body.data[1].rooms[0].id).toEqual(expect.any(String));
    expect(places.body.data[0]).toHaveProperty('latitude');

    const categories = await request(app).get('/api/v1/categories').set(reporterHeaders);
    expect(categories.status).toBe(200);
    expect(categories.body.data.map((c) => c.name)).toEqual(['Électricité', 'Autre']);
    expect(categories.body.data[0]).toMatchObject({ icon: 'zap', art: 'electricity', categoryArt: 'electricity' });
  });

  it('accepte les alias lat/lng pour le lieu le plus proche et répond 404 sans coordonnées valides', async () => {
    const { reporterHeaders } = await makeUsers();
    await Place.create({ name: 'Bloc A', kind: 'Bâtiment', latitude: 12.3714, longitude: -1.5197 });
    await Place.create({ name: 'Loin', kind: 'Extérieur', latitude: 14, longitude: -3 });

    const nearest = await request(app)
      .get('/api/v1/places/nearest?lat=12.3715&lng=-1.5196')
      .set(reporterHeaders);
    expect(nearest.status).toBe(200);
    expect(nearest.body.data.name).toBe('Bloc A');

    const canonical = await request(app)
      .get('/api/v1/places/nearest?latitude=14&longitude=-3')
      .set(reporterHeaders);
    expect(canonical.body.data.name).toBe('Loin');

    const invalid = await request(app).get('/api/v1/places/nearest?lat=abc&lng=-1.5').set(reporterHeaders);
    expectError(invalid, 404, 'NOT_FOUND');

    await Place.deleteMany({});
    const empty = await request(app).get('/api/v1/places/nearest?lat=12&lng=-1').set(reporterHeaders);
    expectError(empty, 404, 'NOT_FOUND');
  });
});

describe('Écriture lieux et catégories : responsable uniquement', () => {
  it('refuse aux demandeurs et techniciens de modifier ou supprimer lieux, salles et catégories', async () => {
    const { reporter } = await makeUsers();
    const tech = await createUser({ name: 'Technicien', email: 'tech@campus.bf', password: 'motdepasse', role: 'technician' });
    const place = await Place.create({ name: 'Bloc protégé', kind: 'Bâtiment', rooms: [{ name: 'Salle 1', kind: 'Bureau' }] });
    const roomId = place.rooms[0].id;
    const category = await Category.create({ name: 'Catégorie protégée', icon: 'info', art: 'generic' });
    for (const user of [reporter, tech]) {
      const headers = bearer(user);
      const forbiddenRequests = [
        request(app).post('/api/v1/places').set(headers).send({ name: 'Intrus', kind: 'Bâtiment' }),
        request(app).patch(`/api/v1/places/${place.id}`).set(headers).send({ name: 'Intrus' }),
        request(app).delete(`/api/v1/places/${place.id}`).set(headers),
        request(app).post(`/api/v1/places/${place.id}/rooms`).set(headers).send({ name: 'Intrus' }),
        request(app).patch(`/api/v1/places/${place.id}/rooms/${roomId}`).set(headers).send({ name: 'Intrus' }),
        request(app).delete(`/api/v1/places/${place.id}/rooms/${roomId}`).set(headers),
        request(app).post('/api/v1/categories').set(headers).send({ name: 'Intrus' }),
        request(app).patch(`/api/v1/categories/${category.id}`).set(headers).send({ name: 'Intrus' }),
        request(app).delete(`/api/v1/categories/${category.id}`).set(headers),
      ];
      for (const response of await Promise.all(forbiddenRequests)) expectError(response, 403, 'FORBIDDEN');
    }
    expect((await Place.findById(place.id)).name).toBe('Bloc protégé');
    expect((await Place.findById(place.id)).rooms).toHaveLength(1);
    expect((await Category.findById(category.id)).name).toBe('Catégorie protégée');
  });

  it('refuse 403 à un demandeur et valide les règles du responsable', async () => {
    const { reporter, reporterHeaders, managerHeaders } = await makeUsers();

    expectError(await request(app).post('/api/v1/places').set(reporterHeaders).send({ name: 'Déchet', kind: 'Extérieur' }), 403, 'FORBIDDEN');
    expectError(await request(app).patch('/api/v1/places/000000000000000000000000').set(reporterHeaders).send({ name: 'X' }), 403, 'FORBIDDEN');
    expectError(await request(app).post('/api/v1/categories').set(reporterHeaders).send({ name: 'X' }), 403, 'FORBIDDEN');

    const created = await request(app).post('/api/v1/places').set(managerHeaders).send({ name: 'Déchet', kind: 'Extérieur' });
    expect(created.status).toBe(201);
    expect(created.body.data).toMatchObject({ name: 'Déchet', kind: 'Extérieur', rooms: [] });
    const placeId = created.body.data.id;

    const duplicate = await request(app).post('/api/v1/places').set(managerHeaders).send({ name: 'déchet', kind: 'Bâtiment' });
    expectError(duplicate, 409, 'CONFLICT');

    const patched = await request(app).patch(`/api/v1/places/${placeId}`).set(managerHeaders).send({ name: 'Déchet B', kind: 'Résidence' });
    expect(patched.status).toBe(200);
    expect(patched.body.data.kind).toBe('Résidence');

    const room = await request(app).post(`/api/v1/places/${placeId}/rooms`).set(managerHeaders).send({ name: 'Ancienne salle', kind: 'Salle de cours' });
    expect(room.status).toBe(201);
    const roomId = room.body.data.rooms[0].id;
    const roomPatched = await request(app)
      .patch(`/api/v1/places/${placeId}/rooms/${roomId}`)
      .set(managerHeaders)
      .send({ name: 'Nouvelle salle', kind: 'Laboratoire' });
    expect(roomPatched.status).toBe(200);
    expect(roomPatched.body.data.rooms[0]).toMatchObject({ name: 'Nouvelle salle', kind: 'Laboratoire' });

    expectError(await request(app).post('/api/v1/places').set(managerHeaders).send({ name: ' ' }), 422, 'VALIDATION_ERROR');
    expectError(await request(app).post(`/api/v1/places/${placeId}/rooms`).set(managerHeaders).send({ name: 'S', kind: 'Inconnu' }), 422, 'VALIDATION_ERROR');
    expect((await request(app).delete(`/api/v1/places/${placeId}/rooms/${roomId}`).set(managerHeaders)).status).toBe(204);
    expect((await request(app).delete(`/api/v1/places/${placeId}`).set(managerHeaders)).status).toBe(204);

    await Category.create({ name: 'Autre', icon: 'info', isOther: true, order: 1 });
    const cat = await request(app).post('/api/v1/categories').set(managerHeaders).send({ name: 'Plomberie', icon: 'droplet' });
    expect(cat.status).toBe(201);
    expect(cat.body.data).toMatchObject({ name: 'Plomberie', art: 'generic' });
    expectError(await request(app).post('/api/v1/categories').set(managerHeaders).send({ name: 'PLOMBERIE' }), 409, 'CONFLICT');
    expect((await request(app).patch(`/api/v1/categories/${cat.body.data.id}`).set(managerHeaders).send({ name: 'Eau' })).status).toBe(200);
    const other = await Category.findOne({ isOther: true });
    expectError(await request(app).patch(`/api/v1/categories/${other.id}`).set(managerHeaders).send({ name: 'Autre2' }), 409, 'CONFLICT');
    expectError(await request(app).delete(`/api/v1/categories/${other.id}`).set(managerHeaders), 409, 'CONFLICT');
    expect((await request(app).delete(`/api/v1/categories/${cat.body.data.id}`).set(managerHeaders)).status).toBe(204);
    expect(reporter.name).toBe('Aminata Ouédraogo');
  });

  it('renomme la salle des pannes existantes', async () => {
    const { reporter, managerHeaders } = await makeUsers();
    const place = await Place.create({ name: 'Bloc A', kind: 'Bâtiment', rooms: [{ name: 'Salle 1', kind: 'Salle de cours' }] });
    const roomId = place.rooms[0].id;
    const ticket = await makeTicket({ reporter, number: 701 });
    await Ticket.updateOne({ _id: ticket._id }, { $set: { place: place._id, room: 'Salle 1' } });

    const res = await request(app)
      .patch(`/api/v1/places/${place.id}/rooms/${roomId}`)
      .set(managerHeaders)
      .send({ name: 'Salle 2' });
    expect(res.status).toBe(200);
    const stored = await Ticket.findById(ticket._id);
    expect(stored.room).toBe('Salle 2');
  });
});

describe('Techniciens', () => {
  it('le responsable consulte les interventions, l’administrateur voit seulement la fiche', async () => {
    const { reporter, managerHeaders } = await makeUsers();
    const admin = await createUser({ name: 'Administrateur', email: 'admin@example.test', password: 'motdepasse', role: 'admin' });
    const tech = await createUser({ name: 'Technicien', email: 'tech@example.test', password: 'motdepasse', role: 'technician' });
    const active = await makeTicket({ reporter, technician: tech, number: 9871, status: 'in_progress' });
    const closed = await makeTicket({ reporter, technician: tech, number: 9872, status: 'closed' });
    const path = `/api/v1/technicians/${tech.id}?currentPage=1&donePage=1&limit=10`;

    const managerView = await request(app).get(path).set(managerHeaders);
    expect(managerView.status).toBe(200);
    expect(managerView.body.data.current.map((ticket) => ticket.id)).toContain(active.id);
    expect(managerView.body.data.done.map((ticket) => ticket.id)).toContain(closed.id);
    expect(managerView.body.data.pagination.current.total).toBe(1);
    expect(managerView.body.data.pagination.done.total).toBe(1);

    const adminView = await request(app).get(path).set(bearer(admin));
    expect(adminView.status).toBe(200);
    expect(adminView.body.data.technician.id).toBe(tech.id);
    expect(adminView.body.data.current).toEqual([]);
    expect(adminView.body.data.done).toEqual([]);
    expect(adminView.body.data.pagination).toEqual({
      current: { page: 1, limit: 10, total: 0 },
      done: { page: 1, limit: 10, total: 0 },
    });
    expect(JSON.stringify(adminView.body.data)).not.toContain(active.id);
    expect(JSON.stringify(adminView.body.data)).not.toContain(closed.id);
  });
  it('refuse aux demandeurs et techniciens la gestion des comptes de technicien', async () => {
    const { reporter } = await makeUsers();
    const tech = await createUser({ name: 'Technicien', email: 'tech@campus.bf', password: 'motdepasse', role: 'technician' });
    for (const user of [reporter, tech]) {
      const headers = bearer(user);
      expectError(await request(app).get('/api/v1/technicians').set(headers), 403, 'FORBIDDEN');
      expectError(await request(app).get(`/api/v1/technicians/${tech.id}`).set(headers), 403, 'FORBIDDEN');
      expectError(await request(app).post('/api/v1/technicians').set(headers).send({ name: 'Intrus', email: 'intrus@campus.bf', specialties: ['Eau'] }), 403, 'FORBIDDEN');
    }
    expect(await User.countDocuments({ email: 'intrus@campus.bf' })).toBe(0);
  });

  it('pagine séparément les interventions actives et terminées sans changer les droits', async () => {
    const { reporter, reporterHeaders, managerHeaders } = await makeUsers();
    const tech = await createUser({ name: 'Technicien', email: 'tech@campus.bf', password: 'motdepasse', role: 'technician' });
    for (const [number, status] of [[1001, 'assigned'], [1002, 'in_progress'], [1003, 'closed'], [1004, 'closed']] as const) {
      await makeTicket({ reporter, technician: tech, number, status });
    }
    const path = `/api/v1/technicians/${tech.id}`;
    expectError(await request(app).get(path).set(reporterHeaders), 403, 'FORBIDDEN');
    const first = await request(app).get(`${path}?currentPage=1&donePage=2&limit=1`).set(managerHeaders);
    expect(first.status).toBe(200);
    expect(first.body.data.technician).toMatchObject({ activeCount: 2, closedCount: 2 });
    expect(first.body.data.current.map((t) => t.code)).toEqual(['FX-1002']);
    expect(first.body.data.done.map((t) => t.code)).toEqual(['FX-1003']);
    expect(first.body.data.pagination).toEqual({
      current: { page: 1, limit: 1, total: 2 },
      done: { page: 2, limit: 1, total: 2 },
    });
    const second = await request(app).get(`${path}?currentPage=2&donePage=1&limit=1`).set(managerHeaders);
    expect(second.body.data.current.map((t) => t.code)).toEqual(['FX-1001']);
    expect(second.body.data.done.map((t) => t.code)).toEqual(['FX-1004']);
    for (const query of ['currentPage=0', 'donePage=0', 'limit=101']) {
      expectError(await request(app).get(`${path}?${query}`).set(managerHeaders), 422, 'VALIDATION_ERROR');
    }
  });

  it('liste et détail manager avec compteurs et DTO de pannes', async () => {
    const { reporter, reporterHeaders, managerHeaders } = await makeUsers();
    expectError(await request(app).get('/api/v1/technicians').set(reporterHeaders), 403, 'FORBIDDEN');

    const tech = await createUser({
      name: 'Issouf Kaboré', email: 'issouf@campus.bf', password: 'motdepasse',
      role: 'technician', specialties: ['Électricité'],
    });
    await makeTicket({ reporter, technician: tech, number: 702, status: 'assigned' });
    await makeTicket({ reporter, technician: tech, number: 701, status: 'closed' });

    const list = await request(app).get('/api/v1/technicians').set(managerHeaders);
    expect(list.status).toBe(200);
    expect(list.body.data).toHaveLength(1);
    expect(list.body.data[0]).toMatchObject({
      id: tech.id, name: 'Issouf Kaboré', role: 'technician', specialties: ['Électricité'],
      activeCount: 1, maxActive: 3, isAvailable: true, closedCount: 1,
    });
    expect(list.body.data[0].since).toMatch(/^[a-zéû.]+ \d{4}$/);

    const detail = await request(app).get(`/api/v1/technicians/${tech.id}`).set(managerHeaders);
    expect(detail.status).toBe(200);
    expect(detail.body.data.technician.id).toBe(tech.id);
    expect(detail.body.data.current).toHaveLength(1);
    expect(detail.body.data.done).toHaveLength(1);
    expect(detail.body.data.current[0]).toMatchObject({ code: 'FX-702', status: 'assigned' });
    expect(detail.body.data.done[0].status).toBe('closed');
    expect(detail.body.data.done[0]).toHaveProperty('categoryArt');

    expectError(await request(app).get(`/api/v1/technicians/${reporter.id}`).set(managerHeaders), 404, 'NOT_FOUND');
  });

  it('crée un technicien avec un mot de passe provisoire aléatoire renvoyé une seule fois', async () => {
    const { reporterHeaders, managerHeaders } = await makeUsers();
    expectError(await request(app).post('/api/v1/technicians').set(reporterHeaders).send({
      name: 'Mariam Sawadogo', email: 'mariam@campus.bf', specialties: ['Eau et plomberie'],
    }), 403, 'FORBIDDEN');

    const res = await request(app).post('/api/v1/technicians').set(managerHeaders).send({
      name: 'Mariam Sawadogo', email: ' MARIAM@campus.bf ', specialties: ['Eau et plomberie'],
    });
    expect(res.status).toBe(201);
    const { temporaryPassword } = res.body.data;
    expect(temporaryPassword.length).toBeGreaterThanOrEqual(12);
    expect(res.body.data).toMatchObject({
      name: 'Mariam Sawadogo', email: 'mariam@campus.bf', role: 'technician',
      activeCount: 0, closedCount: 0, maxActive: 3, isAvailable: true,
    });
    expect(res.body.data.since).toMatch(/^[a-zéû.]+ \d{4}$/);
    const stored = await User.findOne({ email: 'mariam@campus.bf' }).select('+passwordHash');
    expect(stored.passwordHash).not.toBe(temporaryPassword);
    expect(await bcrypt.compare(temporaryPassword, stored.passwordHash)).toBe(true);

    expectError(await request(app).post('/api/v1/technicians').set(managerHeaders).send({
      name: 'Autre Mariam', email: 'mariam@campus.bf', specialties: ['Général'],
    }), 409, 'EMAIL_TAKEN');

    const invalid = await request(app).post('/api/v1/technicians').set(managerHeaders).send({
      name: 'X', email: 'nope', specialties: [],
    });
    expect(invalid.status).toBe(422);
    expect(invalid.body.error.details.name).toEqual(['Entrez le nom complet.']);
    expect(invalid.body.error.details.email).toEqual(['Entrez une adresse e-mail valide.']);
    expect(invalid.body.error.details.specialties).toEqual(['Choisissez au moins une spécialité.']);
  });
});

describe('Utilisateurs et rôles', () => {
  it('refuse au technicien la liste des utilisateurs et la modification des rôles', async () => {
    const { reporter } = await makeUsers();
    const tech = await createUser({ name: 'Technicien', email: 'tech@campus.bf', password: 'motdepasse', role: 'technician' });
    expectError(await request(app).get('/api/v1/users').set(bearer(tech)), 403, 'FORBIDDEN');
    expectError(await request(app).post(`/api/v1/users/${reporter.id}/role`).set(bearer(tech)).send({ role: 'manager' }), 403, 'FORBIDDEN');
    expect((await User.findById(reporter.id)).role).toBe('reporter');
  });

  it('réserve la liste aux responsables et applique la règle de capacité', async () => {
    const { reporter, reporterHeaders, managerHeaders } = await makeUsers();
    const admin = await createUser({ name: 'Admin Test', email: 'admin-roles@example.test', password: 'motdepasse', role: 'admin' });
    const adminHeaders = bearer(admin);
    expectError(await request(app).get('/api/v1/users').set(reporterHeaders), 403, 'FORBIDDEN');

    const tech = await createUser({
      name: 'Issouf Kaboré', email: 'issouf@campus.bf', password: 'motdepasse', role: 'technician', specialties: ['Électricité'],
    });
    const list = await request(app).get('/api/v1/users').set(managerHeaders);
    expect(list.status).toBe(200);
    expect(list.body.data).toHaveLength(2);
    expect(list.body.data[0]).toEqual({
      id: expect.any(String), name: expect.any(String), email: expect.any(String),
      role: expect.any(String), specialties: expect.any(Array), since: expect.any(String),
    });
    expect(JSON.stringify(list.body)).not.toContain('passwordHash');

    expectError(await request(app).post(`/api/v1/users/${reporter.id}/role`).set(reporterHeaders).send({ role: 'manager' }), 403, 'FORBIDDEN');

    expectError(await request(app).post(`/api/v1/users/${reporter.id}/role`).set(managerHeaders).send({ role: 'technician' }), 403, 'FORBIDDEN');
    expectError(await request(app).post(`/api/v1/users/${reporter.id}/role`).set(adminHeaders).send({ role: 'technician' }), 409, 'CONFLICT');
    expect((await User.findById(reporter.id)).role).toBe('reporter');
    await makeTicket({ reporter, technician: tech, number: 703, status: 'in_progress' });
    expectError(await request(app).post(`/api/v1/users/${tech.id}/role`).set(managerHeaders).send({ role: 'reporter' }), 403, 'FORBIDDEN');
    expectError(await request(app).post(`/api/v1/users/${tech.id}/role`).set(adminHeaders).send({ role: 'reporter' }), 409, 'CONFLICT');
    expect((await User.findById(tech.id)).role).toBe('technician');
    await Ticket.deleteMany({ technician: tech._id });
    const downgraded = await request(app).post(`/api/v1/users/${tech.id}/role`).set(adminHeaders).send({ role: 'reporter' });
    expect(downgraded.status).toBe(200);
    const invalid = await request(app).post(`/api/v1/users/${tech.id}/role`).set(adminHeaders).send({ role: 'inconnu' });
    expect(invalid.status).toBe(422);
    expect(invalid.body.error.details.role).toEqual(['Rôle invalide.']);
  });
});

describe('Notifications', () => {
  it('ne renvoie que celles de l’utilisateur connecté, puis marque comme lues', async () => {
    const { reporter, reporterHeaders } = await makeUsers();
    const other = await createUser({ name: 'Paul Zongo', email: 'paul@campus.bf', password: 'motdepasse' });

    const older = await Notification.create({
      user: reporter._id, icon: 'check', text: 'Ancienne notification', unread: false,
      createdAt: new Date(Date.now() - 60_000),
    });
    const recent = await createNotification({ userId: reporter._id, icon: 'wrench', text: 'FX-12 est en cours', ticketId: null });
    const foreign = await createNotification({ userId: other._id, icon: 'alert', text: 'Notification d’un autre', ticketId: null });

    const list = await request(app).get('/api/v1/notifications').set(reporterHeaders);
    expect(list.status).toBe(200);
    expect(list.body.data.map((n) => n.text)).toEqual(['FX-12 est en cours', 'Ancienne notification']);
    expect(list.body.data[0]).toMatchObject({
      id: recent.id, icon: 'wrench', unread: true, ticketId: null,
    });
    expect(list.body.data[0].createdAt).toEqual(recent.createdAt.toISOString());

    const read = await request(app).post(`/api/v1/notifications/${recent.id}/read`).set(reporterHeaders);
    expect(read.status).toBe(204);
    expect(read.text).toBe('');
    expect((await Notification.findById(recent.id)).unread).toBe(false);

    expectError(await request(app).post(`/api/v1/notifications/${foreign.id}/read`).set(reporterHeaders), 404, 'NOT_FOUND');
    expect((await Notification.findById(foreign.id)).unread).toBe(true);

    const readAll = await request(app).post('/api/v1/notifications/read-all').set(reporterHeaders);
    expect(readAll.status).toBe(204);
    expect((await Notification.findById(older.id)).unread).toBe(false);
    expect((await Notification.findById(foreign.id)).unread).toBe(true);
  });
});
