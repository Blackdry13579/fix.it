// @ts-nocheck — scripts de données dynamiques, hors surface API typecheckée.

import 'dotenv/config';
import bcrypt from 'bcryptjs';
import mongoose from 'mongoose';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
import { User } from '../features/auth/user.model.js';
import { Category } from '../features/categories/category.model.js';
import { Notification } from '../features/notifications/notification.model.js';
import { Place } from '../features/places/place.model.js';
import Ticket from '../features/tickets/ticket.model.js';

// Enregistré par ticket.model.js ; on réutilise exactement le même document Counter.
const Counter =
  mongoose.models.Counter ||
  mongoose.model(
    'Counter',
    new mongoose.Schema(
      { _id: { type: String, required: true }, seq: { type: Number, default: 0 } },
      { timestamps: false },
    ),
  );

const SEED_PASSWORD = 'motdepasse';
const LAST_SEEDED_NUMBER = 1054;
const GPS = { latitude: 12.3714, longitude: -1.5197 };
const HOUR = 60 * 60 * 1000;
const DAY = 24 * HOUR;
const DEFAULT_SINCE = new Date('2025-01-01T00:00:00.000Z');

// Port de mock_seed.dart : les clés `key` remplacent les id factices du mock.
const USERS = [
  { key: 'u_aminata', name: 'Aminata Ouédraogo', email: 'aminata.ouedraogo@campus.bf', role: 'reporter' },
  { key: 'u_paul', name: 'Paul Zongo', email: 'paul.zongo@campus.bf', role: 'reporter' },
  { key: 'u_kevin', name: 'Kevin Tapsoba', email: 'kevin.tapsoba@campus.bf', role: 'reporter' },
  { key: 'u_awa', name: 'Awa Kaboré', email: 'awa.kabore@campus.bf', role: 'reporter' },
  { key: 'u_prof', name: 'Prof. Ilboudo', email: 'prof.ilboudo@campus.bf', role: 'reporter' },
  {
    key: 'u_issouf', name: 'Issouf Kaboré', email: 'issouf.kabore@campus.bf', role: 'technician',
    specialties: ['Électricité', 'Portes'], since: new Date('2025-03-01T00:00:00.000Z'),
  },
  {
    key: 'u_mariam', name: 'Mariam Sawadogo', email: 'mariam.sawadogo@campus.bf', role: 'technician',
    specialties: ['Eau et plomberie'], since: new Date('2024-01-01T00:00:00.000Z'),
  },
  {
    key: 'u_harouna', name: 'Harouna Zongo', email: 'harouna.zongo@campus.bf', role: 'technician',
    specialties: ['Matériel', 'Général'], since: new Date('2024-09-01T00:00:00.000Z'),
  },
  {
    key: 'u_fatoumata', name: 'Fatoumata Compaoré', email: 'fatoumata.compaore@campus.bf', role: 'technician',
    specialties: ['Internet', 'Matériel'], since: new Date('2025-06-01T00:00:00.000Z'),
  },
  { key: 'u_salif', name: 'Dr. Salif Traoré', email: 'salif.traore@campus.bf', role: 'manager' },
].map((user) => ({ specialties: [], since: DEFAULT_SINCE, ...user }));

// Le mock ne porte pas de coordonnées : ajout de positions campus plausibles (Ouagadougou).
const PLACES = [
  {
    name: 'Bloc A', kind: 'Bâtiment', latitude: 12.3714, longitude: -1.5197,
    rooms: [
      ['Salle 1', 'Salle de cours'], ['Salle 2', 'Salle de cours'], ['Salle 3', 'Salle de cours'],
      ['Couloir 1er étage', 'Couloir'], ['Toilettes 2e étage', 'Toilettes'],
    ],
  },
  {
    name: 'Bloc B', kind: 'Bâtiment', latitude: 12.3719, longitude: -1.5191,
    rooms: [
      ['Salle 7', 'Salle de cours'], ['Salle 9', 'Salle de cours'], ['Salle 12', 'Salle de cours'],
      ['Labo info', 'Laboratoire'], ['Labo chimie', 'Laboratoire'],
    ],
  },
  {
    name: 'Bibliothèque', kind: 'Bibliothèque', latitude: 12.371, longitude: -1.5204,
    rooms: [
      ['Salle de lecture', 'Salle de cours'], ['Accueil', 'Bureau'], ['Salle des postes', 'Bureau'],
    ],
  },
  {
    name: 'Résidence', kind: 'Résidence', latitude: 12.3702, longitude: -1.5189,
    rooms: [
      ['Chambre 114', 'Autre'], ['Toilettes RDC', 'Toilettes'],
      ['Toilettes 1er étage', 'Toilettes'], ['Couloir RDC', 'Couloir'],
    ],
  },
  {
    name: 'Restaurant U', kind: 'Restaurant', latitude: 12.3708, longitude: -1.5194,
    rooms: [
      ['Entrée principale', 'Autre'], ['Cuisine', 'Autre'], ['Salle à manger', 'Salle de cours'],
    ],
  },
];

const CATEGORIES = [
  ['Électricité', 'zap', 'electricity'],
  ['Eau et plomberie', 'droplet', 'water'],
  ['Matériel', 'monitor', 'equipment'],
  ['Climatisation', 'snow', 'aircon'],
  ['Portes et fenêtres', 'door', 'doors'],
  ['Internet', 'wifi', 'internet'],
  ['Autre', 'info', 'generic', true],
].map(([name, icon, art, isOther = false], order) => ({ name, icon, art, isOther, order }));

const NOTIFICATIONS = [
  { userKey: 'u_aminata', icon: 'wrench', text: 'FX-1049 est en cours : l’intervention a commencé', minutesAgo: 20, ticketNumber: 1049 },
  { userKey: 'u_aminata', icon: 'users', text: 'FX-1044 a été pris en charge', minutesAgo: 180, ticketNumber: 1044 },
  { userKey: 'u_aminata', icon: 'check', text: 'FX-1031 est clôturé', minutesAgo: 5760, unread: false, ticketNumber: 1031 },
  { userKey: 'u_issouf', icon: 'alert', text: 'Intervention urgente affectée : FX-1044 Climatisation en panne', minutesAgo: 10, ticketNumber: 1044 },
  { userKey: 'u_issouf', icon: 'msg', text: 'Nouveau message sur FX-1053 : Interrupteur cassé', minutesAgo: 60, unread: false, ticketNumber: 1053 },
  { userKey: 'u_salif', icon: 'alert', text: 'Blocage sur FX-1037 : Matériel manquant (Fatoumata Compaoré)', minutesAgo: 5, ticketNumber: 1037 },
  { userKey: 'u_salif', icon: 'list', text: 'Nouvelle panne reçue : FX-1054 Lumière du couloir qui grésille', minutesAgo: 30, ticketNumber: 1054 },
  { userKey: 'u_salif', icon: 'check', text: 'FX-1040 a été clôturé par Issouf Kaboré', minutesAgo: 1440, unread: false, ticketNumber: 1040 },
].map((notification) => ({ unread: true, ...notification }));

/** Reconstruit les 29 pannes : les 15 du mock + les 14 numéros manquants de la plage 1026–1054. */
function buildTickets({ ago, nameOf }) {
  const tickets = [];
  const at = (date, hours) => new Date(date.getTime() + hours * HOUR);
  const c = (key, authorRole, text, minutesAgo) => ({
    authorKey: key, authorName: nameOf(key), authorRole, text, createdAt: ago(minutesAgo),
  });

  function add(
    number, title, category, place, room, priority, status, reporter, technician,
    minutesAgo, description, options = {},
  ) {
    const { pub = true, dups = 0, gps = false, comments = [], block = null } = options;
    const createdAt = ago(minutesAgo);
    const closedAt = status === 'closed' ? at(createdAt, 48) : null;
    const log = [{ kind: 'new', text: 'Signalement envoyé', who: nameOf(reporter), createdAt }];
    if (technician) {
      log.push({
        kind: 'assigned', text: `Affecté à ${nameOf(technician)}`,
        who: nameOf('u_salif'), createdAt: at(createdAt, 1),
      });
    }
    if (status === 'in_progress' || status === 'closed') {
      log.push({
        kind: 'in_progress', text: 'Intervention démarrée',
        who: nameOf(technician), createdAt: at(createdAt, 3),
      });
    }
    if (status === 'closed') {
      log.push({ kind: 'closed', text: 'Intervention clôturée', who: nameOf(technician), createdAt: closedAt });
    }
    if (block) {
      log.push({
        kind: 'blocked', text: 'Blocage signalé : Matériel manquant',
        who: nameOf(technician), createdAt: ago(120),
      });
    }
    tickets.push({
      number, title, description, category, place, room, priority, status, reporter, technician,
      isPublic: pub, duplicateCount: dups,
      latitude: gps ? GPS.latitude : null, longitude: gps ? GPS.longitude : null,
      hasPhoto: true, comments, log, block, createdAt, closedAt,
    });
  }

  // Pannes exactes de mock_seed.dart.
  add(1054, 'Lumière du couloir qui grésille', 'Électricité', 'Bloc A', 'Couloir 1er étage', 'low', 'new', 'u_paul', null, 40, 'La lampe grésille depuis ce matin et s’éteint par moments.', { gps: true });
  add(1053, 'Interrupteur cassé à l’entrée', 'Électricité', 'Bloc A', 'Salle 3', 'medium', 'in_progress', 'u_kevin', 'u_issouf', 70, 'L’interrupteur reste enfoncé, la salle ne s’allume plus.', {
    gps: true,
    comments: [c('u_issouf', 'technician', 'Je remplace l’interrupteur, j’ai la pièce.', 40)],
  });
  add(1052, 'Robinet qui goutte', 'Eau et plomberie', 'Bloc A', 'Toilettes 2e étage', 'low', 'new', 'u_kevin', null, 100, 'Le robinet goutte sans arrêt depuis hier.');
  add(1051, 'Lampe grillée dans le couloir', 'Électricité', 'Bloc A', 'Couloir 1er étage', 'medium', 'new', 'u_aminata', null, 130, 'Deux lampes sont éteintes. Le couloir est très sombre le soir.', { gps: true, dups: 2 });
  add(1050, 'Fenêtre cassée', 'Portes et fenêtres', 'Bloc B', 'Salle 7', 'medium', 'new', 'u_awa', null, 160, 'Une vitre est fissurée, le vent entre en classe.');
  add(1049, 'Fuite d’eau sous le lavabo', 'Eau et plomberie', 'Résidence', 'Toilettes RDC', 'urgent', 'in_progress', 'u_aminata', 'u_mariam', 1560, 'L’eau coule sur le sol et le couloir devient glissant.', {
    gps: true, dups: 4,
    comments: [
      c('u_aminata', 'reporter', 'La fuite continue, merci de venir vite.', 1540),
      c('u_mariam', 'technician', 'Je suis sur place. Il faut changer le joint.', 20),
    ],
  });
  add(1046, 'Projecteur qui ne s’allume pas', 'Matériel', 'Bloc B', 'Salle 12', 'medium', 'assigned', 'u_prof', 'u_harouna', 1700, 'Le voyant reste rouge. Cours de 14 h menacé.');
  add(1045, 'Prise électrique hors service', 'Électricité', 'Bloc B', 'Salle 9', 'medium', 'assigned', 'u_kevin', 'u_harouna', 1740, 'Aucune prise ne fonctionne dans le fond de la salle.');
  add(1044, 'Climatisation en panne', 'Climatisation', 'Bibliothèque', 'Salle de lecture', 'urgent', 'assigned', 'u_aminata', 'u_issouf', 1800, 'Il fait très chaud, les étudiants quittent la salle.', {
    gps: true, dups: 6,
    comments: [c('u_salif', 'manager', 'Issouf passe cet après-midi, il apporte une pièce de rechange.', 180)],
  });
  add(1043, 'Imprimante en panne', 'Matériel', 'Bibliothèque', 'Accueil', 'medium', 'in_progress', 'u_awa', 'u_harouna', 1860, 'L’imprimante affiche une erreur de papier bloqué.');
  add(1040, 'Porte qui ne ferme plus', 'Portes et fenêtres', 'Restaurant U', 'Entrée principale', 'low', 'closed', 'u_awa', 'u_issouf', 6 * 1440, 'La serrure bloque et la porte reste ouverte la nuit.');
  add(1037, 'Wi‑Fi coupé au laboratoire', 'Internet', 'Bloc B', 'Labo info', 'urgent', 'in_progress', 'u_prof', 'u_fatoumata', 7 * 1440, 'Plus d’internet dans tout le labo depuis 2 jours.', {
    gps: true, dups: 3,
    block: {
      reason: 'missing_material', note: 'Le routeur du labo est grillé, il en faut un nouveau.',
      thread: [
        c('u_fatoumata', 'technician', 'Il me faut un nouveau routeur pour continuer.', 120),
        c('u_salif', 'manager', 'Je commande un routeur, je te confirme demain matin.', 60),
      ],
    },
  });
  add(1031, 'Prise électrique arrachée', 'Électricité', 'Résidence', 'Chambre 114', 'medium', 'closed', 'u_aminata', 'u_issouf', 12 * 1440, 'La prise pend du mur et fait des étincelles.', { pub: false });
  add(1028, 'Chasse d’eau cassée', 'Eau et plomberie', 'Résidence', 'Toilettes 1er étage', 'medium', 'closed', 'u_aminata', 'u_mariam', 13 * 1440, 'La chasse d’eau ne se remplit plus.');
  add(1026, 'Néon cassé au labo', 'Électricité', 'Bloc B', 'Labo chimie', 'low', 'closed', 'u_paul', 'u_issouf', 16 * 1440, 'Un néon est tombé du plafond.');

  // Compléments pour couvrir tous les numéros 1026–1054 (29 pannes au total).
  add(1027, 'Table bancale en salle de lecture', 'Matériel', 'Bibliothèque', 'Salle de lecture', 'low', 'closed', 'u_awa', 'u_harouna', 20 * 1440, 'La table bouge dès qu’on écrit dessus.');
  add(1029, 'Éclairage défectueux au réfectoire', 'Électricité', 'Restaurant U', 'Salle à manger', 'medium', 'closed', 'u_paul', 'u_issouf', 19 * 1440, 'Deux néons clignotent pendant le service.');
  add(1030, 'Fuite au lavabo du laboratoire', 'Eau et plomberie', 'Bloc B', 'Labo chimie', 'medium', 'closed', 'u_kevin', 'u_mariam', 18 * 1440, 'Le raccord du lavabo fuit en permanence.');
  add(1032, 'Porte de la bibliothèque bloquée', 'Portes et fenêtres', 'Bibliothèque', 'Accueil', 'low', 'closed', 'u_awa', 'u_issouf', 15 * 1440, 'La poignée ne tourne plus, il faut forcer pour entrer.');
  add(1033, 'Wi‑Fi très lent à l’accueil', 'Internet', 'Bibliothèque', 'Accueil', 'medium', 'closed', 'u_prof', 'u_fatoumata', 14 * 1440, 'La connexion coupe toutes les dix minutes.');
  add(1034, 'Climatisation bruyante en salle 2', 'Climatisation', 'Bloc A', 'Salle 2', 'low', 'closed', 'u_kevin', 'u_issouf', 14 * 1440, 'Le ventilateur fait un bruit métallique.');
  add(1035, 'Interrupteur du labo hors service', 'Électricité', 'Bloc B', 'Labo info', 'medium', 'closed', 'u_paul', 'u_issouf', 13.5 * 1440, 'Impossible d’allumer les postes du labo.');
  add(1036, 'Chasse d’eau bloquée au premier étage', 'Eau et plomberie', 'Résidence', 'Toilettes 1er étage', 'low', 'closed', 'u_aminata', 'u_mariam', 13 * 1440, 'Le bouton ne revient plus en place.');
  add(1038, 'Lampe grillée dans la cuisine', 'Électricité', 'Restaurant U', 'Cuisine', 'low', 'closed', 'u_awa', 'u_harouna', 10 * 1440, 'La cuisine reste sombre le soir.');
  add(1039, 'Prise manquante dans la salle des postes', 'Électricité', 'Bibliothèque', 'Salle des postes', 'medium', 'closed', 'u_prof', 'u_harouna', 9 * 1440, 'Les étudiants n’ont aucune prise pour leurs ordinateurs.');
  add(1041, 'Éviers bouchés à la résidence', 'Eau et plomberie', 'Résidence', 'Toilettes RDC', 'medium', 'new', 'u_awa', null, 8 * 1440, 'L’eau ne s’écoule plus du tout.');
  add(1042, 'Fenêtre qui ne se ferme pas au bloc A', 'Portes et fenêtres', 'Bloc A', 'Salle 1', 'medium', 'new', 'u_kevin', null, 8 * 1440, 'Le loquet est cassé, la fenêtre reste entrouverte.');
  add(1047, 'Ordinateur du labo ne démarre plus', 'Matériel', 'Bloc B', 'Labo info', 'medium', 'assigned', 'u_prof', 'u_fatoumata', 1750, 'Le poste reste bloqué sur l’écran noir.');
  add(1048, 'Fuite dans la cuisine du restaurant', 'Eau et plomberie', 'Restaurant U', 'Cuisine', 'urgent', 'in_progress', 'u_awa', 'u_mariam', 1620, 'L’eau coule sous l’évier, le sol est glissant.');

  return tickets;
}

/**
 * Remplit la base de démonstration à partir du mock Flutter.
 * Mongoose doit déjà être connecté (le script CLI s'en charge, pas cette fonction).
 */
export async function seed({ reset = false } = {}) {
  if (reset) {
    await Promise.all(
      [User, Place, Category, Ticket, Notification, Counter].map((model) => model.deleteMany({})),
    );
  }

  const now = new Date();
  const ago = (minutes) => new Date(now.getTime() - minutes * 60 * 1000);
  const nameOf = (key) => USERS.find((user) => user.key === key)?.name ?? '';

  const hashes = new Map(
    await Promise.all(USERS.map(async (user) => [user.email, await bcrypt.hash(SEED_PASSWORD, 10)])),
  );
  await Promise.all(
    USERS.map((user) =>
      User.updateOne(
        { email: user.email },
        {
          $set: {
            name: user.name,
            role: user.role,
            specialties: user.specialties,
            passwordHash: hashes.get(user.email),
          },
          $setOnInsert: { since: user.since, refreshTokens: [] },
        },
        { upsert: true },
      ),
    ),
  );
  const userDocs = await User.find({ email: { $in: USERS.map((user) => user.email) } });
  const userIdByEmail = new Map(userDocs.map((user) => [user.email, user._id]));
  const userIdByKey = new Map(USERS.map((user) => [user.key, userIdByEmail.get(user.email)]));

  await Promise.all(
    PLACES.map((place) =>
      Place.updateOne(
        { name: place.name },
        {
          $set: { kind: place.kind, latitude: place.latitude, longitude: place.longitude },
          $setOnInsert: { rooms: place.rooms.map(([name, kind]) => ({ name, kind })) },
        },
        { upsert: true },
      ),
    ),
  );
  const placeDocs = await Place.find({ name: { $in: PLACES.map((place) => place.name) } });
  const placeIdByName = new Map(placeDocs.map((place) => [place.name, place._id]));

  await Promise.all(
    CATEGORIES.map((category) =>
      Category.updateOne(
        { name: category.name },
        { $set: { icon: category.icon, art: category.art, isOther: category.isOther, order: category.order } },
        { upsert: true },
      ),
    ),
  );
  const categoryDocs = await Category.find({ name: { $in: CATEGORIES.map((category) => category.name) } });
  const categoryIdByName = new Map(categoryDocs.map((category) => [category.name, category._id]));

  const tickets = buildTickets({ ago, nameOf });
  await Promise.all(
    tickets.map((ticket) =>
      Ticket.updateOne(
        { number: ticket.number },
        {
          $setOnInsert: {
            title: ticket.title,
            description: ticket.description,
            category: categoryIdByName.get(ticket.category),
            otherCategory: '',
            place: placeIdByName.get(ticket.place),
            room: ticket.room,
            priority: ticket.priority,
            status: ticket.status,
            reporter: userIdByKey.get(ticket.reporter),
            technician: ticket.technician ? userIdByKey.get(ticket.technician) : null,
            isPublic: ticket.isPublic,
            duplicateCount: ticket.duplicateCount,
            latitude: ticket.latitude,
            longitude: ticket.longitude,
            hasPhoto: ticket.hasPhoto,
            photoUrl: '',
            comments: ticket.comments.map((comment) => ({
              authorId: String(userIdByKey.get(comment.authorKey)),
              authorName: comment.authorName,
              authorRole: comment.authorRole,
              text: comment.text,
              createdAt: comment.createdAt,
            })),
            log: ticket.log,
            block: ticket.block
              ? {
                  reason: ticket.block.reason,
                  note: ticket.block.note,
                  thread: ticket.block.thread.map((comment) => ({
                    authorId: String(userIdByKey.get(comment.authorKey)),
                    authorName: comment.authorName,
                    authorRole: comment.authorRole,
                    text: comment.text,
                    createdAt: comment.createdAt,
                  })),
                }
              : null,
            closedAt: ticket.closedAt,
            createdAt: ticket.createdAt,
          },
        },
        { upsert: true },
      ),
    ),
  );
  const ticketDocs = await Ticket.find({ number: { $in: tickets.map((ticket) => ticket.number) } }).select('_id number');
  const ticketIdByNumber = new Map(ticketDocs.map((ticket) => [ticket.number, ticket._id]));

  // Le hook Ticket incrémente ce compteur : le prochain ticket portera le numéro 1055.
  await Counter.updateOne({ _id: 'ticket_number' }, { $set: { seq: LAST_SEEDED_NUMBER } }, { upsert: true });

  await Promise.all(
    NOTIFICATIONS.map((notification) =>
      Notification.updateOne(
        {
          user: userIdByKey.get(notification.userKey),
          icon: notification.icon,
          text: notification.text,
          ticket: ticketIdByNumber.get(notification.ticketNumber),
        },
        { $setOnInsert: { unread: notification.unread, createdAt: ago(notification.minutesAgo) } },
        { upsert: true },
      ),
    ),
  );

  return {
    reset,
    users: USERS.length,
    places: PLACES.length,
    categories: CATEGORIES.length,
    tickets: tickets.length,
    notifications: NOTIFICATIONS.length,
    nextTicketNumber: LAST_SEEDED_NUMBER + 1,
  };
}

const invokedDirectly =
  Boolean(process.argv[1]) && path.resolve(process.argv[1]) === fileURLToPath(import.meta.url);

if (invokedDirectly) {
  try {
    await mongoose.connect(process.env.MONGODB_URI || 'mongodb://127.0.0.1:27017/fixit');
    const summary = await seed({ reset: process.env.SEED_RESET === '1' });
    console.log(
      `Seed ${summary.reset ? 'avec reset' : 'idempotent'} terminé : ` +
        `${summary.users} utilisateurs, ${summary.places} lieux, ${summary.categories} catégories, ` +
        `${summary.tickets} pannes, ${summary.notifications} notifications. ` +
        `Prochain ticket : FX-${summary.nextTicketNumber}.`,
    );
  } catch (error) {
    console.error('Échec du seed :', error);
    process.exitCode = 1;
  } finally {
    await mongoose.disconnect();
  }
}
