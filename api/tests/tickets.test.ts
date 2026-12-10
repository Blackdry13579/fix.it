import express from 'express';
import mongoose from 'mongoose';
import request from 'supertest';
import { afterAll, afterEach, beforeAll, beforeEach, describe, expect, it, vi } from 'vitest';
import { errorHandler } from '../src/core/errorHandler.js';
import { env } from '../src/config/env.js';
import { ticketsRouter } from '../src/features/tickets/tickets.routes.js';
import Ticket from '../src/features/tickets/ticket.model.js';
import { clearTestDb, closeTestDb, connectTestDb, createUser, signAccess } from './helpers/db.js';

let app;

function ensureModel(name, schema) {
  return mongoose.models[name] || mongoose.model(name, schema);
}

const Category = ensureModel(
  'Category',
  new mongoose.Schema({
    name: String,
    icon: { type: String, default: 'info' },
    art: { type: String, default: 'generic' },
    isOther: { type: Boolean, default: false },
  }),
);

const Place = ensureModel(
  'Place',
  new mongoose.Schema({
    name: String,
    kind: { type: String, default: 'Bâtiment' },
    rooms: [{ name: String, kind: String }],
  }),
);

let Notification;
try {
  const mod = await import('../src/features/notifications/notification.model.js');
  Notification = mod.default || mod.Notification || mongoose.models.Notification;
} catch {}
if (!Notification) {
  Notification = ensureModel(
    'Notification',
    new mongoose.Schema({ user: mongoose.Schema.Types.ObjectId, userId: mongoose.Schema.Types.ObjectId, icon: String, text: String, ticket: mongoose.Schema.Types.ObjectId, ticketId: mongoose.Schema.Types.ObjectId, unread: Boolean, createdAt: Date }),
  );
}

beforeAll(async () => {
  env.CLOUDINARY_CLOUD_NAME = 'fixit-test';
  env.CLOUDINARY_API_KEY = 'cle-test';
  env.CLOUDINARY_API_SECRET = 'secret-test';
  await connectTestDb();
  await Category.init();
  await Place.init();
  await Ticket.init();
  app = express();
  app.use(express.json());
  app.use('/tickets', ticketsRouter);
  app.use(errorHandler);
});

afterEach(async () => {
  vi.unstubAllGlobals();
  await clearTestDb();
});

beforeEach(() => {
  vi.stubGlobal('fetch', vi.fn(async (input: string) => {
    const publicId = decodeURIComponent(new URL(input).pathname.split('/resources/image/upload/')[1]);
    return new Response(JSON.stringify({
      public_id: publicId,
      secure_url: `https://res.cloudinary.com/fixit-test/image/upload/v1/${publicId}.jpg`,
      resource_type: 'image', type: 'upload', format: 'jpg', bytes: 1000,
    }), { status: 200, headers: { 'content-type': 'application/json' } });
  }));
});

afterAll(async () => {
  await closeTestDb();
});

const bearer = (token) => ({ Authorization: `Bearer ${token}` });

function expectError(res, status, code) {
  expect(res.status).toBe(status);
  expect(res.body.error.code).toBe(code);
  expect(res.body.error.message).toEqual(expect.any(String));
  expect(res.body.error.details).toBeDefined();
}

async function seedRefs() {
  const cat = await Category.create({ name: 'Électricité', icon: 'bolt', art: 'electricity', isOther: false });
  const catOther = await Category.create({ name: 'Autre', icon: 'info', art: 'generic', isOther: true });
  const place = await Place.create({ name: 'Bloc A', kind: 'Bâtiment', rooms: [{ name: 'Salle 101', kind: 'Salle de cours' }] });
  const place2 = await Place.create({ name: 'Bloc B', kind: 'Bâtiment', rooms: [] });
  return { cat, catOther, place, place2 };
}

async function createTicketAs(reporter, refs, overrides = {}) {
  const body = {
    title: 'Lampe cassée',
    description: 'La lampe ne marche plus.',
    categoryId: String(refs.cat._id),
    otherCategory: '',
    placeId: String(refs.place._id),
    room: 'Salle 101',
    hasPhoto: true,
    photos: [`https://res.cloudinary.com/fixit-test/image/upload/v1/fixit/${reporter.id}/photo.jpg`],
    latitude: 12.34,
    longitude: -1.23,
    isPublic: true,
    ...overrides,
  };
  const res = await request(app).post('/tickets').set(bearer(signAccess(reporter.id))).send(body);
  return res;
}

describe('Tickets', () => {
  it('admin affecte et suit une panne comme le manager sans remplacer le technicien', async () => {
    const reporter = await createUser({ name: 'Demandeur', email: 'reporter-admin@example.test', password: 'motdepasse', role: 'reporter' });
    const admin = await createUser({ name: 'Administrateur', email: 'admin-cycle@example.test', password: 'motdepasse', role: 'admin' });
    const tech = await createUser({ name: 'Technicien', email: 'tech-admin@example.test', password: 'motdepasse', role: 'technician' });
    const refs = await seedRefs();
    const created = await createTicketAs(reporter, refs, { isPublic: false });
    expect(created.status).toBe(201);
    const id = created.body.data.id;
    const adminHeaders = bearer(signAccess(admin.id));
    expect((await request(app).get(`/tickets/${id}`).set(adminHeaders)).status).toBe(200);
    expect((await request(app).post(`/tickets/${id}/assign`).set(adminHeaders).send({ technicianId: tech.id })).status).toBe(200);
    expect((await request(app).post(`/tickets/${id}/start`).set(adminHeaders)).status).toBe(403);
    expect((await request(app).post(`/tickets/${id}/start`).set(bearer(signAccess(tech.id)))).status).toBe(200);
    expect((await request(app).post(`/tickets/${id}/comments`).set(adminHeaders).send({ text: 'Message de suivi' })).status).toBe(201);
    expect((await request(app).post(`/tickets/${id}/close`).set(adminHeaders).send({ note: 'Impossible' })).status).toBe(403);
    expect((await request(app).post(`/tickets/${id}/close`).set(bearer(signAccess(tech.id))).send({ note: 'Réparation effectuée' })).status).toBe(200);
    const result = await request(app).get(`/tickets/${id}`).set(bearer(signAccess(reporter.id)));
    expect(result.body.data.status).toBe('closed');
    expect(result.body.data.technician).toBeUndefined();
    expect(result.body.data.log).toBeUndefined();
    expect(result.body.data.comments.some(c => c.text === 'Message de suivi')).toBe(true);
  });

  it('parcours complet : création, affectation, intervention et suivi du demandeur', async () => {
    const reporter = await createUser({ name: 'Demandeur', email: 'demandeur@campus.bf', password: 'motdepasse', role: 'reporter' });
    const manager = await createUser({ name: 'Responsable', email: 'responsable@campus.bf', password: 'motdepasse', role: 'manager' });
    const technician = await createUser({ name: 'Technicien', email: 'technicien@campus.bf', password: 'motdepasse', role: 'technician' });
    const otherTech = await createUser({ name: 'Autre technicien', email: 'autretech@campus.bf', password: 'motdepasse', role: 'technician' });
    const refs = await seedRefs();
    const created = await createTicketAs(reporter, refs);
    expect(created.status).toBe(201);
    const id = created.body.data.id;
    expect(created.body.data.status).toBe('new');
    expect(created.body.data.photos).toHaveLength(1);

    const assigned = await request(app).post(`/tickets/${id}/assign`).set(bearer(signAccess(manager.id))).send({ technicianId: technician.id });
    expect(assigned.status).toBe(200);
    expect(assigned.body.data.status).toBe('assigned');
    expect((await request(app).post(`/tickets/${id}/start`).set(bearer(signAccess(technician.id)))).body.data.status).toBe('in_progress');
    expect((await request(app).post(`/tickets/${id}/close`).set(bearer(signAccess(otherTech.id))).send({ note: 'Terminé' })).status).toBe(403);
    const closed = await request(app).post(`/tickets/${id}/close`).set(bearer(signAccess(technician.id))).send({ note: 'Lampe remplacée' });
    expect(closed.status).toBe(200);
    expect(closed.body.data.status).toBe('closed');
    const detail = await request(app).get(`/tickets/${id}`).set(bearer(signAccess(reporter.id)));
    expect(detail.status).toBe(200);
    expect(detail.body.data.status).toBe('closed');
    expect(detail.body.data.technician).toBeUndefined();
    expect(detail.body.data.log).toBeUndefined();
  });
  it('valide les filtres et les coordonnées GPS sans erreur interne', async () => {
    const reporter = await createUser({ name: 'Rep', email: 'rep@campus.bf', password: 'motdepasse', role: 'reporter' });
    const refs = await seedRefs();
    const headers = bearer(signAccess(reporter.id));
    expectError(await request(app).get('/tickets/incorrect').set(headers), 404, 'NOT_FOUND');
    for (const path of ['/tickets?categoryId=pas-un-id', '/tickets?status=inconnu', '/tickets?scope=inconnu', '/tickets/duplicates?placeId=incorrect', '/tickets/duplicates?categoryId=incorrect']) {
      expectError(await request(app).get(path).set(headers), 422, 'VALIDATION_ERROR');
    }
    expectError(await createTicketAs(reporter, refs, { latitude: 91 }), 422, 'VALIDATION_ERROR');
    expectError(await createTicketAs(reporter, refs, { longitude: -181 }), 422, 'VALIDATION_ERROR');
    expect((await request(app).get('/tickets?unknown=ignored').set(headers)).status).toBe(200);
  });

  it('rejette une photo absente, une réponse incohérente et un fournisseur indisponible', async () => {
    const reporter = await createUser({ name: 'Rep', email: 'rep@campus.bf', password: 'motdepasse', role: 'reporter' });
    const refs = await seedRefs();
    vi.mocked(fetch).mockResolvedValueOnce(new Response('', { status: 404 }));
    expectError(await createTicketAs(reporter, refs), 422, 'VALIDATION_ERROR');
    vi.mocked(fetch).mockResolvedValueOnce(new Response(JSON.stringify({ public_id: 'autre', secure_url: 'https://example.test/fake.jpg', resource_type: 'image', type: 'upload', format: 'jpg', bytes: 1000 }), { status: 200 }));
    expectError(await createTicketAs(reporter, refs), 422, 'VALIDATION_ERROR');
    vi.mocked(fetch).mockRejectedValueOnce(new Error('réseau indisponible'));
    expectError(await createTicketAs(reporter, refs), 503, 'UPLOADS_UNAVAILABLE');
    expect(await Ticket.countDocuments()).toBe(0);
  });

  it('pagine les pannes et les doublons visibles après filtrage des droits', async () => {
    const owner = await createUser({ name: 'Rep', email: 'rep@campus.bf', password: 'motdepasse', role: 'reporter' });
    const other = await createUser({ name: 'Autre', email: 'autre@campus.bf', password: 'motdepasse', role: 'reporter' });
    const refs = await seedRefs();
    expect((await createTicketAs(owner, refs, { isPublic: true })).status).toBe(201);
    expect((await createTicketAs(owner, refs, { isPublic: false })).status).toBe(201);
    const headers = bearer(signAccess(other.id));
    for (const path of ['/tickets', `/tickets/duplicates?categoryId=${refs.cat.id}&placeId=${refs.place.id}`]) {
      const separator = path.includes('?') ? '&' : '?';
      const page = await request(app).get(`${path}${separator}page=1&limit=1`).set(headers);
      expect(page.status).toBe(200);
      expect(page.body.data).toHaveLength(1);
      expect(page.headers['x-total-count']).toBe('1');
      expect(page.headers['x-page']).toBe('1');
      expectError(await request(app).get(`${path}${separator}limit=101`).set(headers), 422, 'VALIDATION_ERROR');
    }
  });

  it('création : reporter uniquement, public par défaut, photo obligatoire, autres champs ignorés', async () => {
    const reporter = await createUser({ name: 'Rep', email: 'rep@campus.bf', password: 'motdepasse', role: 'reporter' });
    const refs = await seedRefs();

    const noPhoto = await request(app)
      .post('/tickets')
      .set(bearer(signAccess(reporter.id)))
      .send({ title: 'Lampe cassée', categoryId: String(refs.cat._id), placeId: String(refs.place._id), hasPhoto: false });
    expectError(noPhoto, 422, 'VALIDATION_ERROR');
    expect(noPhoto.body.error.details.photo).toBeDefined();

    const res = await createTicketAs(reporter, refs, { status: 'closed', priority: 'urgent', reporterId: 'hack', isPublic: undefined });
    expect(res.status).toBe(201);
    const t = res.body.data;
    expect(t.status).toBe('new');
    expect(t.priority).toBe('medium');
    expect(t.isPublic).toBe(true);
    expect(t.isOwn).toBe(true);
    expect(t.photos).toEqual([`https://res.cloudinary.com/fixit-test/image/upload/v1/fixit/${reporter.id}/photo.jpg`]);
    expect(vi.mocked(fetch)).toHaveBeenCalledWith(
      `https://api.cloudinary.com/v1_1/fixit-test/resources/image/upload/fixit/${reporter.id}/photo`,
      expect.objectContaining({ redirect: 'error', headers: { Authorization: `Basic ${Buffer.from('cle-test:secret-test').toString('base64')}` } }),
    );
    expect(JSON.stringify(res.body)).not.toContain('secret-test');
    expect(t.code).toMatch(/^FX-\d+$/);
    expect(t.reporterName).toBeUndefined(); // reporter viewer
    expect(t.technician).toBeUndefined();
    expect(t.isBlocked).toBeUndefined();

    const inDb = await Ticket.findById(t.id);
    expect(String(inDb.reporter)).toBe(String(reporter._id));
  });

  it('refuse plus de trois photos et les photos d’un autre utilisateur', async () => {
    const reporter = await createUser({ name: 'Rep', email: 'rep@campus.bf', password: 'motdepasse', role: 'reporter' });
    const refs = await seedRefs();
    const own = `https://res.cloudinary.com/fixit-test/image/upload/v1/fixit/${reporter.id}/photo.jpg`;
    expect((await createTicketAs(reporter, refs, { photos: [own, own, own, own] })).status).toBe(422);
    expect((await createTicketAs(reporter, refs, { photos: ['https://res.cloudinary.com/fixit-test/image/upload/v1/fixit/autre/photo.jpg'] })).status).toBe(422);
    expect((await createTicketAs(reporter, refs, { photos: ['http://127.0.0.1/private.jpg'] })).status).toBe(422);
    expect(fetch).not.toHaveBeenCalled();
  });

  it('réserve la création au demandeur et l’affectation au responsable', async () => {
    const reporter = await createUser({ name: 'Rep', email: 'rep@campus.bf', password: 'motdepasse', role: 'reporter' });
    const manager = await createUser({ name: 'Mgr', email: 'mgr@campus.bf', password: 'motdepasse', role: 'manager' });
    const tech = await createUser({ name: 'Tech', email: 'tech@campus.bf', password: 'motdepasse', role: 'technician' });
    const refs = await seedRefs();
    const created = await createTicketAs(reporter, refs);
    expect(created.status).toBe(201);
    expectError(await createTicketAs(manager, refs), 403, 'FORBIDDEN');
    expectError(await createTicketAs(tech, refs), 403, 'FORBIDDEN');
    const id = created.body.data.id;
    for (const user of [reporter, tech]) {
      const response = await request(app).post(`/tickets/${id}/assign`).set(bearer(signAccess(user.id))).send({ technicianId: String(tech.id) });
      expectError(response, 403, 'FORBIDDEN');
    }
    const assigned = await request(app).post(`/tickets/${id}/assign`).set(bearer(signAccess(manager.id))).send({ technicianId: String(tech.id) });
    expect(assigned.status).toBe(200);
    expect(assigned.body.data.technician.id).toBe(String(tech.id));
  });

  it('visibilité : un technicien ne voit pas une panne privée non affectée (404)', async () => {
    const reporter = await createUser({ name: 'Rep', email: 'rep@campus.bf', password: 'motdepasse', role: 'reporter' });
    const tech = await createUser({ name: 'Tech', email: 'tech@campus.bf', password: 'motdepasse', role: 'technician' });
    const refs = await seedRefs();
    const created = await createTicketAs(reporter, refs, { isPublic: false });
    expect(created.status).toBe(201);

    const res = await request(app).get(`/tickets/${created.body.data.id}`).set(bearer(signAccess(tech.id)));
    expectError(res, 404, 'NOT_FOUND');
  });

  it('un demandeur voit ses pannes et les pannes publiques, pas les pannes privées des autres', async () => {
    const owner = await createUser({ name: 'Rep', email: 'rep@campus.bf', password: 'motdepasse', role: 'reporter' });
    const other = await createUser({ name: 'Autre', email: 'autre@campus.bf', password: 'motdepasse', role: 'reporter' });
    const refs = await seedRefs();
    const privateTicket = await createTicketAs(owner, refs, { isPublic: false });
    const publicTicket = await createTicketAs(owner, refs, { isPublic: true });
    expect(privateTicket.status).toBe(201);
    expect(publicTicket.status).toBe(201);
    const ownRead = await request(app).get(`/tickets/${privateTicket.body.data.id}`).set(bearer(signAccess(owner.id)));
    expect(ownRead.status).toBe(200);
    const otherPrivateRead = await request(app).get(`/tickets/${privateTicket.body.data.id}`).set(bearer(signAccess(other.id)));
    expectError(otherPrivateRead, 404, 'NOT_FOUND');
    const otherPublicRead = await request(app).get(`/tickets/${publicTicket.body.data.id}`).set(bearer(signAccess(other.id)));
    expect(otherPublicRead.status).toBe(200);
    expect(otherPublicRead.body.data.technician).toBeUndefined();
  });

  it('doublons : endpoint avant /:id et filtre public non clôturé même catégorie/lieu', async () => {
    const reporter = await createUser({ name: 'Rep', email: 'rep@campus.bf', password: 'motdepasse', role: 'reporter' });
    const refs = await seedRefs();
    const t1 = await createTicketAs(reporter, refs, { isPublic: true });
    const t2 = await createTicketAs(reporter, refs, { isPublic: false, title: 'Autre panne' });
    expect(t1.status).toBe(201);
    expect(t2.status).toBe(201);

    const res = await request(app)
      .get(`/tickets/duplicates?categoryId=${refs.cat._id}&placeId=${refs.place._id}`)
      .set(bearer(signAccess(reporter.id)));
    expect(res.status).toBe(200);
    const ids = res.body.data.map((t) => t.id);
    expect(ids).toContain(t1.body.data.id);
    expect(ids).not.toContain(t2.body.data.id); // private
  });

  it('masque log/block/technician/reporterName/isBlocked pour le reporter en détail', async () => {
    const reporter = await createUser({ name: 'Rep', email: 'rep@campus.bf', password: 'motdepasse', role: 'reporter' });
    const manager = await createUser({ name: 'Mgr', email: 'mgr@campus.bf', password: 'motdepasse', role: 'manager' });
    const tech = await createUser({ name: 'Tech', email: 'tech@campus.bf', password: 'motdepasse', role: 'technician' });
    const refs = await seedRefs();
    const created = await createTicketAs(reporter, refs);
    const id = created.body.data.id;

    await request(app).post(`/tickets/${id}/assign`).set(bearer(signAccess(manager.id))).send({ technicianId: String(tech._id) });
    await request(app).post(`/tickets/${id}/start`).set(bearer(signAccess(tech.id)));
    await request(app).post(`/tickets/${id}/comments`).set(bearer(signAccess(tech.id))).send({ text: 'On regarde.' });

    const detail = await request(app).get(`/tickets/${id}`).set(bearer(signAccess(reporter.id)));
    expect(detail.status).toBe(200);
    const t = detail.body.data;
    expect(t.technician).toBeUndefined();
    expect(t.log).toBeUndefined();
    expect(t.block).toBeUndefined();
    expect(t.reporterName).toBeUndefined();
    expect(t.isBlocked).toBeUndefined();
    expect(t.comments).toHaveLength(1);
    expect(t.comments[0].authorId).toBe('staff');
    expect(t.comments[0].authorName).toBe('Équipe technique');
    expect(t.comments[0].authorRole).toBe('technician');
  });

  it('plusone : reporter peut confirmer, 409 si clôturée', async () => {
    const reporter = await createUser({ name: 'Rep', email: 'rep@campus.bf', password: 'motdepasse', role: 'reporter' });
    const manager = await createUser({ name: 'Mgr', email: 'mgr@campus.bf', password: 'motdepasse', role: 'manager' });
    const tech = await createUser({ name: 'Tech', email: 'tech@campus.bf', password: 'motdepasse', role: 'technician' });
    const refs = await seedRefs();
    const created = await createTicketAs(reporter, refs);
    const id = created.body.data.id;

    const p1 = await request(app).post(`/tickets/${id}/plusone`).set(bearer(signAccess(reporter.id)));
    expect(p1.status).toBe(200);
    expect(p1.body.data.duplicateCount).toBe(1);

    await request(app).post(`/tickets/${id}/assign`).set(bearer(signAccess(manager.id))).send({ technicianId: String(tech._id) });
    await request(app).post(`/tickets/${id}/start`).set(bearer(signAccess(tech.id)));
    await request(app).post(`/tickets/${id}/close`).set(bearer(signAccess(tech.id))).send({ note: 'Réparé' });

    const p2 = await request(app).post(`/tickets/${id}/plusone`).set(bearer(signAccess(reporter.id)));
    expectError(p2, 409, 'CONFLICT');
  });

  it('assignation : 4e intervention active -> 409 TECHNICIAN_BUSY', async () => {
    const reporter = await createUser({ name: 'Rep', email: 'rep@campus.bf', password: 'motdepasse', role: 'reporter' });
    const manager = await createUser({ name: 'Mgr', email: 'mgr@campus.bf', password: 'motdepasse', role: 'manager' });
    const tech = await createUser({ name: 'Tech', email: 'tech@campus.bf', password: 'motdepasse', role: 'technician' });
    const refs = await seedRefs();

    const ids = [];
    for (let i = 0; i < 4; i++) {
      const r = await createTicketAs(reporter, refs, { title: `Panne ${i + 1}` });
      expect(r.status).toBe(201);
      ids.push(r.body.data.id);
    }
    for (let i = 0; i < 3; i++) {
      const a = await request(app).post(`/tickets/${ids[i]}/assign`).set(bearer(signAccess(manager.id))).send({ technicianId: String(tech._id) });
      expect(a.status).toBe(200);
    }
    const fourth = await request(app).post(`/tickets/${ids[3]}/assign`).set(bearer(signAccess(manager.id))).send({ technicianId: String(tech._id) });
    expectError(fourth, 409, 'TECHNICIAN_BUSY');
  });

  it('start par un autre technicien -> 403, close sans note -> 422', async () => {
    const reporter = await createUser({ name: 'Rep', email: 'rep@campus.bf', password: 'motdepasse', role: 'reporter' });
    const manager = await createUser({ name: 'Mgr', email: 'mgr@campus.bf', password: 'motdepasse', role: 'manager' });
    const tech = await createUser({ name: 'Tech', email: 'tech@campus.bf', password: 'motdepasse', role: 'technician' });
    const other = await createUser({ name: 'Other', email: 'other@campus.bf', password: 'motdepasse', role: 'technician' });
    const refs = await seedRefs();
    const created = await createTicketAs(reporter, refs);
    const id = created.body.data.id;

    await request(app).post(`/tickets/${id}/assign`).set(bearer(signAccess(manager.id))).send({ technicianId: String(tech._id) });

    const startOther = await request(app).post(`/tickets/${id}/start`).set(bearer(signAccess(other.id)));
    expectError(startOther, 403, 'FORBIDDEN');

    const startOk = await request(app).post(`/tickets/${id}/start`).set(bearer(signAccess(tech.id)));
    expect(startOk.status).toBe(200);

    const closeOther = await request(app).post(`/tickets/${id}/close`).set(bearer(signAccess(other.id))).send({ note: 'Réparé' });
    expectError(closeOther, 403, 'FORBIDDEN');
    const closeReporter = await request(app).post(`/tickets/${id}/close`).set(bearer(signAccess(reporter.id))).send({ note: 'Réparé' });
    expectError(closeReporter, 403, 'FORBIDDEN');
    const closeManager = await request(app).post(`/tickets/${id}/close`).set(bearer(signAccess(manager.id))).send({ note: 'Réparé' });
    expectError(closeManager, 403, 'FORBIDDEN');

    const closeNoNote = await request(app).post(`/tickets/${id}/close`).set(bearer(signAccess(tech.id))).send({});
    expectError(closeNoNote, 422, 'VALIDATION_ERROR');
    expect(closeNoNote.body.error.details.note).toBeDefined();

    const closeOk = await request(app).post(`/tickets/${id}/close`).set(bearer(signAccess(tech.id))).send({ note: 'Réparé' });
    expect(closeOk.status).toBe(200);
    expect(closeOk.body.data.status).toBe('closed');
  });

  it('commentaire : technicien non affecté -> 403, commentaire valide crée notification', async () => {
    const reporter = await createUser({ name: 'Rep', email: 'rep@campus.bf', password: 'motdepasse', role: 'reporter' });
    const manager = await createUser({ name: 'Mgr', email: 'mgr@campus.bf', password: 'motdepasse', role: 'manager' });
    const tech = await createUser({ name: 'Tech', email: 'tech@campus.bf', password: 'motdepasse', role: 'technician' });
    const otherTech = await createUser({ name: 'Other', email: 'other@campus.bf', password: 'motdepasse', role: 'technician' });
    const refs = await seedRefs();
    const created = await createTicketAs(reporter, refs);
    const id = created.body.data.id;

    await request(app).post(`/tickets/${id}/assign`).set(bearer(signAccess(manager.id))).send({ technicianId: String(tech._id) });

    const forbidden = await request(app).post(`/tickets/${id}/comments`).set(bearer(signAccess(otherTech.id))).send({ text: 'Salut' });
    expectError(forbidden, 404, 'NOT_FOUND');

    const ok = await request(app).post(`/tickets/${id}/comments`).set(bearer(signAccess(reporter.id))).send({ text: 'Bonjour' });
    expect(ok.status).toBe(201);
    expect(ok.body.data.comments.some((c) => c.text === 'Bonjour')).toBe(true);

    // notification créée pour destinataires concernés sauf auteur
    const notifs = await Notification.find({ $or: [{ ticketId: new mongoose.Types.ObjectId(id) }, { ticket: new mongoose.Types.ObjectId(id) }] }).lean();
    const texts = notifs.map((n) => n.text);
    expect(texts.some((t) => t.includes('Nouveau message sur'))).toBe(true);
  });

  it('un autre reporter sur une panne publique ne peut pas commenter -> 403', async () => {
    const reporter = await createUser({ name: 'Rep', email: 'rep@campus.bf', password: 'motdepasse', role: 'reporter' });
    const otherReporter = await createUser({ name: 'Other Rep', email: 'other-rep@campus.bf', password: 'motdepasse', role: 'reporter' });
    const refs = await seedRefs();
    const created = await createTicketAs(reporter, refs, { isPublic: true });
    expect(created.status).toBe(201);

    const res = await request(app)
      .post(`/tickets/${created.body.data.id}/comments`)
      .set(bearer(signAccess(otherReporter.id)))
      .send({ text: 'Je confirme' });
    expectError(res, 403, 'FORBIDDEN');
  });

  it('un autre reporter sur une panne publique reçoit comments: [] dans le détail', async () => {
    const reporter = await createUser({ name: 'Rep', email: 'rep@campus.bf', password: 'motdepasse', role: 'reporter' });
    const otherReporter = await createUser({ name: 'Other Rep', email: 'other-rep@campus.bf', password: 'motdepasse', role: 'reporter' });
    const manager = await createUser({ name: 'Mgr', email: 'mgr@campus.bf', password: 'motdepasse', role: 'manager' });
    const tech = await createUser({ name: 'Tech', email: 'tech@campus.bf', password: 'motdepasse', role: 'technician' });
    const refs = await seedRefs();
    const created = await createTicketAs(reporter, refs, { isPublic: true });
    const id = created.body.data.id;

    await request(app).post(`/tickets/${id}/assign`).set(bearer(signAccess(manager.id))).send({ technicianId: String(tech._id) });
    await request(app).post(`/tickets/${id}/comments`).set(bearer(signAccess(reporter.id))).send({ text: 'Message owner' });
    await request(app).post(`/tickets/${id}/comments`).set(bearer(signAccess(tech.id))).send({ text: 'Message tech' });
    await request(app).post(`/tickets/${id}/comments`).set(bearer(signAccess(manager.id))).send({ text: 'Message manager' });

    const detail = await request(app).get(`/tickets/${id}`).set(bearer(signAccess(otherReporter.id)));
    expect(detail.status).toBe(200);
    expect(detail.body.data.comments).toEqual([]);
  });

  it('le propriétaire et le manager voient les commentaires des participants, pas un legacy d\'un autre reporter', async () => {
    const reporter = await createUser({ name: 'Rep', email: 'rep@campus.bf', password: 'motdepasse', role: 'reporter' });
    const otherReporter = await createUser({ name: 'Other Rep', email: 'other-rep@campus.bf', password: 'motdepasse', role: 'reporter' });
    const manager = await createUser({ name: 'Mgr', email: 'mgr@campus.bf', password: 'motdepasse', role: 'manager' });
    const tech = await createUser({ name: 'Tech', email: 'tech@campus.bf', password: 'motdepasse', role: 'technician' });
    const refs = await seedRefs();
    const created = await createTicketAs(reporter, refs, { isPublic: true });
    const id = created.body.data.id;

    await request(app).post(`/tickets/${id}/assign`).set(bearer(signAccess(manager.id))).send({ technicianId: String(tech._id) });
    await request(app).post(`/tickets/${id}/comments`).set(bearer(signAccess(reporter.id))).send({ text: 'Message owner' });
    await request(app).post(`/tickets/${id}/comments`).set(bearer(signAccess(tech.id))).send({ text: 'Message tech' });
    await request(app).post(`/tickets/${id}/comments`).set(bearer(signAccess(manager.id))).send({ text: 'Message manager' });

    await Ticket.findByIdAndUpdate(id, {
      $push: {
        comments: {
          authorId: String(otherReporter._id),
          authorName: otherReporter.name,
          authorRole: 'reporter',
          text: 'Message intrus',
          createdAt: new Date(),
        },
      },
    });

    const ownerDetail = await request(app).get(`/tickets/${id}`).set(bearer(signAccess(reporter.id)));
    expect(ownerDetail.status).toBe(200);
    const ownerTexts = ownerDetail.body.data.comments.map((c) => c.text);
    expect(ownerTexts).toEqual(expect.arrayContaining(['Message owner', 'Message tech', 'Message manager']));
    expect(ownerTexts).not.toContain('Message intrus');

    const managerDetail = await request(app).get(`/tickets/${id}`).set(bearer(signAccess(manager.id)));
    expect(managerDetail.status).toBe(200);
    const managerTexts = managerDetail.body.data.comments.map((c) => c.text);
    expect(managerTexts).toEqual(expect.arrayContaining(['Message owner', 'Message tech', 'Message manager']));
    expect(managerTexts).not.toContain('Message intrus');
  });

  it('admin gère les mêmes signalements que le manager sans devenir technicien', async () => {
    const [reporter, manager, admin, tech] = await Promise.all([
      createUser({ name: 'Demandeur', email: 'owner@example.test', password: 'motdepasse', role: 'reporter' }),
      createUser({ name: 'Responsable', email: 'manager@example.test', password: 'motdepasse', role: 'manager' }),
      createUser({ name: 'Administrateur', email: 'admin@example.test', password: 'motdepasse', role: 'admin' }),
      createUser({ name: 'Technicien', email: 'tech@example.test', password: 'motdepasse', role: 'technician' }),
    ]);
    const refs = await seedRefs();
    const created = await createTicketAs(reporter, refs, { isPublic: false });
    expect(created.status).toBe(201);
    const id = created.body.data.id;
    expect(await Notification.countDocuments({ user: admin._id, ticket: id })).toBe(1);
    const headers = bearer(signAccess(admin.id));
    const list = await request(app).get('/tickets').set(headers);
    expect(list.status).toBe(200);
    expect(list.body.data.some((t) => t.id === id)).toBe(true);
    const assigned = await request(app).post(`/tickets/${id}/assign`).set(headers).send({ technicianId: String(tech._id) });
    expect(assigned.status).toBe(200);
    expect(assigned.body.data.technician.id).toBe(String(tech._id));
    expect((await request(app).post(`/tickets/${id}/start`).set(headers)).status).toBe(403);
    expect((await request(app).post(`/tickets/${id}/close`).set(headers).send({ note: 'terminé' })).status).toBe(403);
    const message = await request(app).post(`/tickets/${id}/comments`).set(headers).send({ text: 'Réponse admin' });
    expect(message.status).toBe(201);
    expect(message.body.data.comments.some((c) => c.text === 'Réponse admin')).toBe(true);
    const owner = await request(app).get(`/tickets/${id}`).set(bearer(signAccess(reporter.id)));
    expect(owner.body.data.comments.some((c) => c.text === 'Réponse admin')).toBe(true);
    expect(owner.body.data.technician).toBeUndefined();
    await request(app).post(`/tickets/${id}/start`).set(bearer(signAccess(tech.id)));
    await request(app).post(`/tickets/${id}/block`).set(bearer(signAccess(tech.id))).send({ reason: 'access', note: 'Porte fermée' });
    const blockMsg = await request(app).post(`/tickets/${id}/block/messages`).set(headers).send({ text: 'Message interne admin' });
    expect(blockMsg.status).toBe(201);
    expect(blockMsg.body.data.block.thread.some((c) => c.text === 'Message interne admin')).toBe(true);
    const managerView = await request(app).get(`/tickets/${id}`).set(bearer(signAccess(manager.id)));
    expect(managerView.body.data.block.thread.some((c) => c.text === 'Message interne admin')).toBe(true);
    expect((await request(app).post(`/tickets/${id}/unblock`).set(headers)).status).toBe(200);
  });

  it('block / unblock : règles et notifications', async () => {
    const reporter = await createUser({ name: 'Rep', email: 'rep@campus.bf', password: 'motdepasse', role: 'reporter' });
    const manager = await createUser({ name: 'Mgr', email: 'mgr@campus.bf', password: 'motdepasse', role: 'manager' });
    const tech = await createUser({ name: 'Tech', email: 'tech@campus.bf', password: 'motdepasse', role: 'technician' });
    const refs = await seedRefs();
    const created = await createTicketAs(reporter, refs);
    const id = created.body.data.id;

    await request(app).post(`/tickets/${id}/assign`).set(bearer(signAccess(manager.id))).send({ technicianId: String(tech._id) });
    await request(app).post(`/tickets/${id}/start`).set(bearer(signAccess(tech.id)));

    const badBlock = await request(app).post(`/tickets/${id}/block`).set(bearer(signAccess(tech.id))).send({ reason: 'nope', note: '' });
    expectError(badBlock, 422, 'VALIDATION_ERROR');

    const blocked = await request(app).post(`/tickets/${id}/block`).set(bearer(signAccess(tech.id))).send({ reason: 'missing_material', note: 'Besoin d’un câble' });
    expect(blocked.status).toBe(200);
    expect(blocked.body.data.isBlocked).toBe(true);
    expect(blocked.body.data.block.reason).toBe('missing_material');

    const second = await request(app).post(`/tickets/${id}/block`).set(bearer(signAccess(tech.id))).send({ reason: 'access', note: 'Porte fermée' });
    expectError(second, 409, 'CONFLICT');

    const unblocked = await request(app).post(`/tickets/${id}/unblock`).set(bearer(signAccess(manager.id)));
    expect(unblocked.status).toBe(200);
    expect(unblocked.body.data.isBlocked).toBe(false);
    expect(unblocked.body.data.block).toBeNull();

    const unblockAgain = await request(app).post(`/tickets/${id}/unblock`).set(bearer(signAccess(manager.id)));
    expectError(unblockAgain, 409, 'CONFLICT');
  });

  it('block/messages : technicien ou manager, 409 sans blocage, notifications', async () => {
    const reporter = await createUser({ name: 'Rep', email: 'rep@campus.bf', password: 'motdepasse', role: 'reporter' });
    const manager = await createUser({ name: 'Mgr', email: 'mgr@campus.bf', password: 'motdepasse', role: 'manager' });
    const tech = await createUser({ name: 'Tech', email: 'tech@campus.bf', password: 'motdepasse', role: 'technician' });
    const refs = await seedRefs();
    const created = await createTicketAs(reporter, refs);
    const id = created.body.data.id;

    const noBlock = await request(app).post(`/tickets/${id}/block/messages`).set(bearer(signAccess(manager.id))).send({ text: 'hello' });
    expect(noBlock.status).toBe(409);

    await request(app).post(`/tickets/${id}/assign`).set(bearer(signAccess(manager.id))).send({ technicianId: String(tech._id) });
    await request(app).post(`/tickets/${id}/start`).set(bearer(signAccess(tech.id)));
    await request(app).post(`/tickets/${id}/block`).set(bearer(signAccess(tech.id))).send({ reason: 'access', note: 'Porte fermée' });

    const ownerBlockMessage = await request(app).post(`/tickets/${id}/block/messages`).set(bearer(signAccess(reporter.id))).send({ text: 'Message interne' });
    expectError(ownerBlockMessage, 403, 'FORBIDDEN');
    const ownerComment = await request(app).post(`/tickets/${id}/comments`).set(bearer(signAccess(reporter.id))).send({ text: 'Message normal' });
    expect(ownerComment.status).toBe(201);

    const mgrMsg = await request(app).post(`/tickets/${id}/block/messages`).set(bearer(signAccess(manager.id))).send({ text: 'Je m’en occupe' });
    expect(mgrMsg.status).toBe(201);
    expect(mgrMsg.body.data.block.thread.some((m) => m.text === 'Je m’en occupe')).toBe(true);

    const techMsg = await request(app).post(`/tickets/${id}/block/messages`).set(bearer(signAccess(tech.id))).send({ text: 'Merci' });
    expect(techMsg.status).toBe(201);

    const notifs = await Notification.find({
      $or: [{ ticketId: new mongoose.Types.ObjectId(id) }, { ticket: new mongoose.Types.ObjectId(id) }],
    }).lean();
    const texts = notifs.map((n) => n.text);
    expect(texts.some((t) => t.includes('Le responsable a répondu sur'))).toBe(true);
    expect(texts.some((t) => t.includes('Message de') && t.includes('blocage'))).toBe(true);
  });
});
