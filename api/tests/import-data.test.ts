import bcrypt from 'bcryptjs';
import mongoose from 'mongoose';
import { afterAll, afterEach, beforeAll, describe, expect, it } from 'vitest';
import { User } from '../src/features/auth/user.model.js';
import { Category } from '../src/features/categories/category.model.js';
import { Notification } from '../src/features/notifications/notification.model.js';
import { Place } from '../src/features/places/place.model.js';
import Ticket from '../src/features/tickets/ticket.model.js';
import { importData } from '../src/scripts/import-data.js';
import { clearTestDb, closeTestDb, connectTestDb } from './helpers/db.js';

// Jeu de données fictif : les mots de passe sont fournis explicitement, aucun n'est inventé.
const MANAGER = 'camille.diallo@exemple.bf';
const REPORTER = 'nadia.sanogo@exemple.bf';
const DATA = {
  users: [
    {
      name: 'Camille Diallo',
      email: MANAGER,
      password: 'MotDePasse-Camille-2026!',
      role: 'manager',
      since: '2024-04-01T00:00:00.000Z',
    },
    {
      name: 'Nadia Sanogo',
      email: REPORTER,
      password: 'un-autre-mot-de-passe-2026',
      role: 'reporter',
      specialties: ['Eau et plomberie'],
      since: '2025-02-10T00:00:00.000Z',
    },
  ],
  places: [
    {
      name: 'Bâtiment Nord',
      kind: 'Bâtiment',
      latitude: 12.3714,
      longitude: -1.5197,
      rooms: [{ name: 'Salle 4', kind: 'Salle de cours' }, 'Couloir'],
    },
  ],
  categories: [{ name: 'Eau et plomberie', icon: 'droplet', art: 'water', order: 2 }],
  tickets: [
    {
      number: 2101,
      title: 'Robinet qui fuit dans le couloir',
      categoryName: 'Eau et plomberie',
      placeName: 'Bâtiment Nord',
      reporterEmail: REPORTER,
      status: 'new',
      priority: 'urgent',
      room: 'Couloir',
      description: 'Le robinier goutte en permanence depuis ce matin.',
      isPublic: false,
      createdAt: '2026-11-20T08:00:00.000Z',
      log: [{ kind: 'new', text: 'Signalement reçu', who: 'Nadia Sanogo', createdAt: '2026-11-20T08:00:00.000Z' }],
    },
    {
      number: 2104,
      title: 'Chasse d’eau bloquée en salle 4',
      categoryName: 'Eau et plomberie',
      placeName: 'Bâtiment Nord',
      reporterEmail: MANAGER,
      technicianEmail: REPORTER,
      status: 'in_progress',
      createdAt: '2026-11-21T10:30:00.000Z',
      comments: [
        { authorEmail: REPORTER, text: 'Je passe cet après-midi avec les outils.', createdAt: '2026-11-21T11:00:00.000Z' },
      ],
      block: {
        reason: 'missing_material',
        note: 'Il faut un nouveau mécanisme.',
        thread: [{ authorEmail: MANAGER, text: 'Le matériel est commandé.' }],
      },
    },
  ],
  notifications: [
    {
      userEmail: MANAGER,
      icon: 'list',
      text: 'Nouvelle panne reçue : FX-2101 Robinet qui fuit dans le couloir',
      ticketNumber: 2101,
      unread: true,
      createdAt: '2026-11-20T08:01:00.000Z',
    },
  ],
};

const Counter = mongoose.model('Counter');

beforeAll(async () => {
  await connectTestDb();
  await Promise.all([User.init(), Place.init(), Category.init(), Ticket.init(), Notification.init()]);
});

afterEach(async () => {
  await clearTestDb();
});

afterAll(async () => {
  await closeTestDb();
});

describe('Import de données réelles', () => {
  it('importe le jeu de données et résout les références par e-mail et par nom', async () => {
    const summary = await importData({ data: DATA });

    expect(summary).toEqual({ users: 2, places: 1, categories: 1, tickets: 2, notifications: 1 });

    const users = await User.find().select('+passwordHash');
    expect(users).toHaveLength(2);
    const manager = users.find((user) => user.email === MANAGER);
    expect(manager).toMatchObject({ name: 'Camille Diallo', role: 'manager', specialties: [] });
    expect(manager.since.toISOString()).toBe('2024-04-01T00:00:00.000Z');
    expect(await bcrypt.compare('MotDePasse-Camille-2026!', manager.passwordHash)).toBe(true);
    expect(await bcrypt.compare('motdepasse', manager.passwordHash)).toBe(false);
    const reporter = users.find((user) => user.email === REPORTER);
    expect(reporter.role).toBe('reporter');
    expect(reporter.specialties).toEqual(['Eau et plomberie']);
    expect(reporter.passwordHash).toMatch(/^\$2[aby]\$10\$/);
    expect(await bcrypt.compare('un-autre-mot-de-passe-2026', reporter.passwordHash)).toBe(true);

    const place = await Place.findOne({ name: 'Bâtiment Nord' });
    expect(place).toMatchObject({ kind: 'Bâtiment', latitude: 12.3714, longitude: -1.5197 });
    expect(place.rooms.map((room) => [room.name, room.kind])).toEqual([
      ['Salle 4', 'Salle de cours'],
      ['Couloir', 'Autre'],
    ]);
    expect(await Category.findOne({ name: 'Eau et plomberie' })).toMatchObject({
      icon: 'droplet', art: 'water', order: 2, isOther: false,
    });

    const tickets = await Ticket.find().sort({ number: 1 });
    expect(tickets.map((ticket) => ticket.number)).toEqual([2101, 2104]);
    const [first, second] = tickets;
    expect(first).toMatchObject({
      title: 'Robinet qui fuit dans le couloir', room: 'Couloir', status: 'new',
      priority: 'urgent', isPublic: false, technician: null,
    });
    expect(first.createdAt.toISOString()).toBe('2026-11-20T08:00:00.000Z');
    expect(first.log).toHaveLength(1);
    expect(first.log[0]).toMatchObject({ kind: 'new', text: 'Signalement reçu', who: 'Nadia Sanogo' });
    expect(String(first.reporter)).toBe(String(reporter._id));
    expect(String(first.category)).toBe(String((await Category.findOne())._id));
    expect(String(first.place)).toBe(String(place._id));

    expect(second).toMatchObject({ status: 'in_progress', priority: 'medium', isPublic: true });
    expect(String(second.technician)).toBe(String(reporter._id));
    expect(second.comments).toHaveLength(1);
    expect(second.comments[0]).toMatchObject({
      authorId: String(reporter._id), authorName: 'Nadia Sanogo', authorRole: 'reporter',
      text: 'Je passe cet après-midi avec les outils.',
    });
    expect(second.block).toMatchObject({ reason: 'missing_material', note: 'Il faut un nouveau mécanisme.' });
    expect(second.block.thread).toHaveLength(1);
    expect(second.block.thread[0].authorName).toBe('Camille Diallo');

    const notification = await Notification.findOne();
    expect(notification).toMatchObject({ icon: 'list', unread: true, text: DATA.notifications[0].text });
    expect(String(notification.user)).toBe(String(manager._id));
    expect(String(notification.ticket)).toBe(String(first._id));
    expect(notification.createdAt.toISOString()).toBe('2026-11-20T08:01:00.000Z');

    expect((await Counter.findById('ticket_number')).seq).toBe(2104);
    const next = await Ticket.create({
      title: 'Panne suivant le compteur', category: first.category, place: place._id, reporter: reporter._id,
    });
    expect(next.number).toBe(2105);
  });

  it('est idempotent : un second import ne crée aucun doublon et rétablit les valeurs du JSON', async () => {
    await importData({ data: DATA });
    await User.updateOne({ email: MANAGER }, { $set: { name: 'Nom temporaire' } });

    const summary = await importData({ data: DATA });

    expect(summary).toEqual({ users: 2, places: 1, categories: 1, tickets: 2, notifications: 1 });
    expect(await User.countDocuments()).toBe(2);
    expect(await Place.countDocuments()).toBe(1);
    expect(await Category.countDocuments()).toBe(1);
    expect(await Ticket.countDocuments()).toBe(2);
    expect(await Notification.countDocuments()).toBe(1);
    expect(await Counter.countDocuments()).toBe(1);
    expect((await User.findOne({ email: MANAGER })).name).toBe('Camille Diallo');
    expect((await Counter.findById('ticket_number')).seq).toBe(2104);
  });

  it('reset: true repart de zéro et supprime les données étrangères', async () => {
    await importData({ data: DATA });
    await User.create({ name: 'Ancien compte', email: 'ancien@exemple.bf', passwordHash: 'x' });
    await Ticket.create({
      number: 9999, title: 'Ancienne panne', category: (await Category.findOne())._id,
      place: (await Place.findOne())._id, reporter: (await User.findOne({ email: MANAGER }))._id,
    });

    const summary = await importData({ data: DATA, reset: true });

    expect(summary).toEqual({ users: 2, places: 1, categories: 1, tickets: 2, notifications: 1 });
    expect(await User.countDocuments()).toBe(2);
    expect(await User.countDocuments({ email: 'ancien@exemple.bf' })).toBe(0);
    expect(await Ticket.countDocuments({ number: 9999 })).toBe(0);
    expect(await Ticket.countDocuments()).toBe(2);
    expect(await Notification.countDocuments()).toBe(1);
    expect((await Counter.findById('ticket_number')).seq).toBe(2104);
  });

  it('accepte les identifiants MongoDB en repli des noms et e-mails', async () => {
    await importData({ data: DATA });
    const [userId, placeId, categoryId] = (
      await Promise.all([User.findOne({ email: REPORTER }), Place.findOne(), Category.findOne()])
    ).map((doc) => String(doc._id));

    const byId = structuredClone(DATA);
    const ticket = byId.tickets[0];
    ticket.categoryId = categoryId;
    ticket.placeId = placeId;
    ticket.reporterId = userId;
    delete ticket.categoryName;
    delete ticket.placeName;
    delete ticket.reporterEmail;

    await expect(importData({ data: byId })).resolves.toMatchObject({ tickets: 2 });
    const reloaded = await Ticket.findOne({ number: 2101 });
    expect(String(reloaded.category)).toBe(categoryId);
    expect(String(reloaded.place)).toBe(placeId);
    expect(String(reloaded.reporter)).toBe(userId);
  });

  it('refuse les références introuvables et les mots de passe absents', async () => {
    const missingCategory = structuredClone(DATA);
    missingCategory.tickets[0].categoryName = 'Catégorie inexistante';
    await expect(importData({ data: missingCategory })).rejects.toThrow(/Catégorie introuvable/);
    expect(await Ticket.countDocuments()).toBe(0);

    const missingPassword = structuredClone(DATA);
    delete missingPassword.users[0].password;
    await expect(importData({ data: missingPassword })).rejects.toThrow(/mot de passe/i);
    expect(await User.countDocuments()).toBe(0);
  });
});
