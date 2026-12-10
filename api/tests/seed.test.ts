import bcrypt from 'bcryptjs';
import mongoose from 'mongoose';
import { afterAll, afterEach, beforeAll, describe, expect, it } from 'vitest';
import { User } from '../src/features/auth/user.model.js';
import { Category } from '../src/features/categories/category.model.js';
import { Notification } from '../src/features/notifications/notification.model.js';
import { Place } from '../src/features/places/place.model.js';
import Ticket from '../src/features/tickets/ticket.model.js';
import { seed } from '../src/scripts/seed.js';
import { clearTestDb, closeTestDb, connectTestDb } from './helpers/db.js';

const DEMO_ACCOUNTS = [
  ['aminata.ouedraogo@campus.bf', 'reporter'],
  ['issouf.kabore@campus.bf', 'technician'],
  ['salif.traore@campus.bf', 'manager'],
];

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

describe('Seed MongoDB du mock Flutter', () => {
  it('est idempotent : deux appels ne créent aucun doublon', async () => {
    await seed();
    await seed();

    expect(await User.countDocuments()).toBe(10);
    expect(await Place.countDocuments()).toBe(5);
    expect(await Category.countDocuments()).toBe(7);
    expect(await Ticket.countDocuments()).toBe(29);
    expect(await Notification.countDocuments()).toBe(8);
    expect(await Counter.countDocuments()).toBe(1);
  });

  it('crée les 3 comptes démo avec le mot de passe motdepasse haché (coût 10)', async () => {
    await seed();

    for (const [email, role] of DEMO_ACCOUNTS) {
      const user = await User.findOne({ email }).select('+passwordHash');
      expect(user, email).not.toBeNull();
      expect(user.role).toBe(role);
      expect(user.passwordHash).toMatch(/^\$2[aby]\$10\$/);
      expect(await bcrypt.compare('motdepasse', user.passwordHash)).toBe(true);
    }

    const hashes = await User.find().select('+passwordHash');
    expect(hashes).toHaveLength(10);
    for (const user of hashes) {
      expect(await bcrypt.compare('motdepasse', user.passwordHash)).toBe(true);
    }
  });

  it('porte les 5 lieux avec coordonnées et les 7 catégories, Autre en dernier', async () => {
    await seed();

    const places = await Place.find().sort({ name: 1 });
    expect([...places.map((place) => place.name)].sort(new Intl.Collator('fr').compare)).toEqual([
      'Bibliothèque', 'Bloc A', 'Bloc B', 'Résidence', 'Restaurant U',
    ]);
    for (const place of places) {
      expect(typeof place.latitude).toBe('number');
      expect(typeof place.longitude).toBe('number');
      expect(place.rooms.length).toBeGreaterThan(0);
    }
    expect(places.find((place) => place.name === 'Bloc A').rooms).toHaveLength(5);

    const categories = await Category.find().sort({ isOther: 1, order: 1, name: 1 });
    expect(categories.map((category) => category.name)).toEqual([
      'Électricité', 'Eau et plomberie', 'Matériel', 'Climatisation',
      'Portes et fenêtres', 'Internet', 'Autre',
    ]);
    expect(categories[0]).toMatchObject({ icon: 'zap', art: 'electricity', order: 0 });
    expect(categories.at(-1)).toMatchObject({ art: 'generic', isOther: true, order: 6 });
  });

  it('porte 29 pannes numérotées de 1026 à 1054, avec historique et blocage du mock', async () => {
    await seed();

    const tickets = await Ticket.find().sort({ number: 1 });
    const numbers = tickets.map((ticket) => ticket.number);
    expect(numbers).toHaveLength(29);
    expect(new Set(numbers).size).toBe(29);
    expect(numbers[0]).toBe(1026);
    expect(numbers.at(-1)).toBe(1054);

    const byNumber = new Map(tickets.map((ticket) => [ticket.number, ticket]));
    const names = new Map((await User.find()).map((user) => [String(user._id), user.name]));
    const placeNames = new Map((await Place.find()).map((place) => [String(place._id), place.name]));
    const categoryNames = new Map((await Category.find()).map((category) => [String(category._id), category.name]));

    const latest = byNumber.get(1054);
    expect(latest).toMatchObject({
      title: 'Lumière du couloir qui grésille',
      description: 'La lampe grésille depuis ce matin et s’éteint par moments.',
      room: 'Couloir 1er étage',
      priority: 'low',
      status: 'new',
      isPublic: true,
      duplicateCount: 0,
      hasPhoto: true,
      latitude: 12.3714,
      longitude: -1.5197,
    });
    expect(names.get(String(latest.reporter))).toBe('Paul Zongo');
    expect(latest.technician).toBeNull();
    expect(categoryNames.get(String(latest.category))).toBe('Électricité');
    expect(placeNames.get(String(latest.place))).toBe('Bloc A');
    expect(latest.createdAt).toBeInstanceOf(Date);
    expect(latest.comments).toHaveLength(0);
    expect(latest.log).toHaveLength(1);
    expect(latest.log[0]).toMatchObject({ kind: 'new', text: 'Signalement envoyé', who: 'Paul Zongo' });
    expect(latest.block).toBeNull();

    const leaking = byNumber.get(1049);
    expect(leaking.comments.map((comment) => comment.text)).toEqual([
      'La fuite continue, merci de venir vite.',
      'Je suis sur place. Il faut changer le joint.',
    ]);
    expect(leaking.log.map((entry) => entry.kind)).toEqual(['new', 'assigned', 'in_progress']);
    expect(leaking.duplicateCount).toBe(4);
    expect(leaking.status).toBe('in_progress');

    const blocked = byNumber.get(1037);
    expect(blocked.block).toMatchObject({ reason: 'missing_material' });
    expect(blocked.block.thread).toHaveLength(2);
    expect(blocked.log.at(-1)).toMatchObject({ kind: 'blocked', text: 'Blocage signalé : Matériel manquant' });

    expect(byNumber.get(1031).isPublic).toBe(false);
    expect(byNumber.get(1026).status).toBe('closed');
    expect(byNumber.get(1026).closedAt).toBeInstanceOf(Date);
  });

  it('apparie les 8 notifications du mock et initialise le compteur à 1054', async () => {
    await seed();

    const notifications = await Notification.find();
    expect(notifications).toHaveLength(8);
    const users = new Map((await User.find()).map((user) => [String(user._id), user.email]));
    const tickets = new Map((await Ticket.find()).map((ticket) => [String(ticket._id), ticket.number]));

    const byText = new Map(notifications.map((notification) => [notification.text, notification]));
    expect(byText.get('FX-1049 est en cours : l’intervention a commencé')).toMatchObject({
      icon: 'wrench', unread: true, createdAt: expect.any(Date),
    });
    expect(users.get(String(byText.get('FX-1049 est en cours : l’intervention a commencé').user))).toBe('aminata.ouedraogo@campus.bf');
    expect(users.get(String(byText.get('Intervention urgente affectée : FX-1044 Climatisation en panne').user))).toBe('issouf.kabore@campus.bf');
    expect(users.get(String(byText.get('Blocage sur FX-1037 : Matériel manquant (Fatoumata Compaoré)').user))).toBe('salif.traore@campus.bf');
    expect(byText.get('FX-1031 est clôturé').unread).toBe(false);
    expect(tickets.get(String(byText.get('Nouvelle panne reçue : FX-1054 Lumière du couloir qui grésille').ticket))).toBe(1054);

    const counter = await Counter.findById('ticket_number');
    expect(counter).not.toBeNull();
    expect(counter.seq).toBe(1054);

    const category = await Category.findOne({ isOther: false });
    const place = await Place.findOne();
    const reporter = await User.findOne({ role: 'reporter' });
    const next = await Ticket.create({
      title: 'Panne de test du compteur', description: 'Test',
      category: category._id, place: place._id, reporter: reporter._id,
      hasPhoto: true,
    });
    expect(next.number).toBe(1055);
  });

  it('seed({ reset: true }) repart de zéro sans doublon', async () => {
    await seed();
    await User.create({ name: 'Ancien compte', email: 'ancien@campus.bf', passwordHash: 'x' });

    const summary = await seed({ reset: true });

    expect(summary).toMatchObject({ reset: true, users: 10, places: 5, categories: 7, tickets: 29, notifications: 8 });
    expect(await User.countDocuments()).toBe(10);
    expect(await User.countDocuments({ email: 'ancien@campus.bf' })).toBe(0);
    expect(await Place.countDocuments()).toBe(5);
    expect(await Category.countDocuments()).toBe(7);
    expect(await Ticket.countDocuments()).toBe(29);
    expect(await Notification.countDocuments()).toBe(8);
    expect((await Counter.findById('ticket_number')).seq).toBe(1054);
  });
});
