// @ts-nocheck — scripts de données dynamiques, hors surface API typecheckée.

import 'dotenv/config';
import bcrypt from 'bcryptjs';
import fs from 'node:fs/promises';
import mongoose from 'mongoose';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
import { z } from 'zod';
import { notFound, validationError } from '../core/errors.js';
import { User } from '../features/auth/user.model.js';
import { Category } from '../features/categories/category.model.js';
import { Notification } from '../features/notifications/notification.model.js';
import { PLACE_KINDS, ROOM_KINDS, Place } from '../features/places/place.model.js';
import { blockReasons } from '../features/tickets/tickets.schemas.js';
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

const ROLES = ['reporter', 'technician', 'manager'];
const STATUSES = ['new', 'assigned', 'in_progress', 'closed'];
const PRIORITIES = ['urgent', 'medium', 'low'];
const COLLATION = { locale: 'fr', strength: 2 };
const BCRYPT_ROUNDS = 10;

const nonEmpty = z.string().trim().min(1);
const emailField = z.string().trim().toLowerCase().email('Adresse e-mail invalide.');
const objectIdField = z.string().trim().regex(/^[0-9a-fA-F]{24}$/, 'Identifiant MongoDB invalide.');
const dateField = z.coerce.date();
const roleField = z.enum(ROLES);

/** Exige au moins l'une des deux clés de référence (nom/e-mail ou identifiant). */
function requireOneOf(first, second) {
  return (value, ctx) => {
    if (!value[first] && !value[second]) {
      ctx.addIssue({
        code: 'custom',
        path: [first],
        message: `Renseignez ${first} ou ${second}.`,
      });
    }
  };
}

const commentSchema = z
  .strictObject({
    authorEmail: emailField.optional(),
    authorId: objectIdField.optional(),
    authorName: nonEmpty.optional(),
    authorRole: roleField.optional(),
    text: nonEmpty,
    createdAt: dateField.optional(),
  })
  .superRefine(requireOneOf('authorEmail', 'authorId'));

const roomSchema = z.union([
  nonEmpty,
  z.strictObject({ name: nonEmpty, kind: z.enum(ROOM_KINDS).optional() }),
]);

const userSchema = z.strictObject({
  name: nonEmpty,
  email: emailField,
  // Aucun mot de passe par défaut : la valeur doit venir du fichier JSON.
  password: z.string({ error: 'Le mot de passe est obligatoire.' }).min(1, 'Le mot de passe est obligatoire.'),
  role: z.enum([...ROLES, 'admin']),
  specialties: z.array(nonEmpty).optional(),
  since: dateField.optional(),
});

const placeSchema = z.strictObject({
  name: nonEmpty,
  kind: z.enum(PLACE_KINDS),
  latitude: z.number().min(-90).max(90).optional().nullable(),
  longitude: z.number().min(-180).max(180).optional().nullable(),
  rooms: z.array(roomSchema).optional(),
});

const categorySchema = z.strictObject({
  name: nonEmpty,
  icon: nonEmpty.optional(),
  art: nonEmpty.optional(),
  isOther: z.boolean().optional(),
  order: z.number().int().optional(),
});

const ticketSchema = z
  .strictObject({
    number: z.number().int().positive(),
    title: nonEmpty,
    categoryName: nonEmpty.optional(),
    categoryId: objectIdField.optional(),
    placeName: nonEmpty.optional(),
    placeId: objectIdField.optional(),
    reporterEmail: emailField.optional(),
    reporterId: objectIdField.optional(),
    technicianEmail: emailField.optional(),
    status: z.enum(STATUSES),
    priority: z.enum(PRIORITIES).optional(),
    room: z.string().optional(),
    description: z.string().optional(),
    isPublic: z.boolean().optional(),
    createdAt: dateField.optional(),
    closedAt: dateField.optional().nullable(),
    comments: z.array(commentSchema).optional(),
    log: z
      .array(
        z.strictObject({
          kind: nonEmpty,
          text: nonEmpty,
          who: z.string().optional(),
          createdAt: dateField.optional(),
        }),
      )
      .optional(),
    block: z
      .union([
        z.null(),
        z.strictObject({
          reason: z.enum(blockReasons),
          note: nonEmpty,
          thread: z.array(commentSchema).optional(),
        }),
      ])
      .optional(),
  })
  .superRefine(requireOneOf('categoryName', 'categoryId'))
  .superRefine(requireOneOf('placeName', 'placeId'))
  .superRefine(requireOneOf('reporterEmail', 'reporterId'));

const notificationSchema = z
  .strictObject({
    userEmail: emailField.optional(),
    userId: objectIdField.optional(),
    icon: nonEmpty,
    text: nonEmpty,
    ticketNumber: z.number().int().positive().optional(),
    unread: z.boolean().optional(),
    createdAt: dateField.optional(),
  })
  .superRefine(requireOneOf('userEmail', 'userId'));

export const importSchema = z.strictObject({
  users: z.array(userSchema).optional(),
  places: z.array(placeSchema).optional(),
  categories: z.array(categorySchema).optional(),
  tickets: z.array(ticketSchema).optional(),
  notifications: z.array(notificationSchema).optional(),
});

/** Détails Zod avec le chemin complet (ex. users.0.password). */
function zodIssueDetails(error) {
  const details = {};
  for (const issue of error.issues) {
    const field = issue.path.length ? issue.path.join('.') : '_form';
    (details[field] ??= []).push(issue.message);
  }
  return details;
}

/** Erreur 422 avec le détail des champs directement dans le message. */
function invalidData(details) {
  const error = validationError(details);
  const fields = Object.entries(details)
    .map(([field, messages]) => `${field} : ${messages.join(', ')}`)
    .join(' ; ');
  error.message = fields ? `${error.message} ${fields}` : error.message;
  return error;
}

/** Compare les noms comme les index uniques MongoDB (casse et accents ignorés). */
function foldName(value) {
  return value.normalize('NFD').replace(/[\u0300-\u036f]/g, '').toLocaleLowerCase('fr');
}

function assertUnique(items, keyOf, label) {
  const seen = new Set();
  for (const [index, item] of items.entries()) {
    const key = keyOf(item);
    if (seen.has(key)) {
      throw invalidData({ [label]: [`Valeur dupliquée à l'index ${index} : ${key}.`] });
    }
    seen.add(key);
  }
}

/**
 * Vérifie toutes les références avant la première écriture : un import invalide
 * ne laisse pas des utilisateurs ou des lieux partiellement insérés.
 */
async function preflightReferences({ users, places, categories, tickets, notifications }, reset) {
  const jsonUserEmails = new Set(users.map((user) => user.email));
  const jsonPlaceNames = new Set(places.map((place) => foldName(place.name)));
  const jsonCategoryNames = new Set(categories.map((category) => foldName(category.name)));
  const jsonTicketNumbers = new Set(tickets.map((ticket) => ticket.number));

  const userIds = new Set();
  const placeIds = new Set();
  const categoryIds = new Set();
  const ticketNumbers = new Set();
  const placeNames = new Set();
  const categoryNames = new Set();
  const userEmails = new Set();

  const collectUser = ({ email, id }) => {
    if (email) userEmails.add(email);
    if (id) userIds.add(id);
  };
  const collectTicket = (ticket) => {
    collectUser({ email: ticket.reporterEmail, id: ticket.reporterId });
    collectUser({ email: ticket.technicianEmail });
    if (ticket.placeName) placeNames.add(ticket.placeName);
    if (ticket.placeId) placeIds.add(ticket.placeId);
    if (ticket.categoryName) categoryNames.add(ticket.categoryName);
    if (ticket.categoryId) categoryIds.add(ticket.categoryId);
    for (const comment of [...(ticket.comments ?? []), ...(ticket.block?.thread ?? [])]) {
      collectUser({ email: comment.authorEmail, id: comment.authorId });
    }
  };
  tickets.forEach(collectTicket);
  for (const notification of notifications) {
    collectUser({ email: notification.userEmail, id: notification.userId });
    if (notification.ticketNumber) ticketNumbers.add(notification.ticketNumber);
  }

  const [dbUsers, dbUsersById, dbPlaces, dbPlacesById, dbCategories, dbCategoriesById, dbTickets] =
    await Promise.all([
      reset ? [] : User.find({ email: { $in: [...userEmails] } }).select('email').lean(),
      reset ? [] : User.find({ _id: { $in: [...userIds] } }).select('_id').lean(),
      reset ? [] : Place.find({ name: { $in: [...placeNames] } }).collation(COLLATION).select('name').lean(),
      reset ? [] : Place.find({ _id: { $in: [...placeIds] } }).select('_id').lean(),
      reset ? [] : Category.find({ name: { $in: [...categoryNames] } }).collation(COLLATION).select('name').lean(),
      reset ? [] : Category.find({ _id: { $in: [...categoryIds] } }).select('_id').lean(),
      reset ? [] : Ticket.find({ number: { $in: [...ticketNumbers] } }).select('number').lean(),
    ]);

  const knownUserEmails = new Set(dbUsers.map((user) => user.email));
  const knownUserIds = new Set(dbUsersById.map((user) => String(user._id)));
  const knownPlaceNames = new Set(dbPlaces.map((place) => foldName(place.name)));
  const knownPlaceIds = new Set(dbPlacesById.map((place) => String(place._id)));
  const knownCategoryNames = new Set(dbCategories.map((category) => foldName(category.name)));
  const knownCategoryIds = new Set(dbCategoriesById.map((category) => String(category._id)));
  const knownTicketNumbers = new Set(dbTickets.map((ticket) => ticket.number));

  const checkUser = ({ email, id }, context) => {
    if (email && (jsonUserEmails.has(email) || knownUserEmails.has(email))) return;
    if (id && knownUserIds.has(id)) return;
    throw notFound(
      `Utilisateur introuvable (${context}) : ${email ?? id}. ` +
        'Ajoutez-le dans "users" ou importez-le avant de référencer cette panne.',
    );
  };
  const checkPlace = ({ name, id }) => {
    if (name && (jsonPlaceNames.has(foldName(name)) || knownPlaceNames.has(foldName(name)))) return;
    if (id && knownPlaceIds.has(id)) return;
    throw notFound(`Lieu introuvable : ${name ?? id}. Ajoutez-le dans "places".`);
  };
  const checkCategory = ({ name, id }) => {
    if (name && (jsonCategoryNames.has(foldName(name)) || knownCategoryNames.has(foldName(name)))) return;
    if (id && knownCategoryIds.has(id)) return;
    throw notFound(`Catégorie introuvable : ${name ?? id}. Ajoutez-la dans "categories".`);
  };

  for (const ticket of tickets) {
    checkCategory({ name: ticket.categoryName, id: ticket.categoryId });
    checkPlace({ name: ticket.placeName, id: ticket.placeId });
    checkUser({ email: ticket.reporterEmail, id: ticket.reporterId }, 'demandeur');
    if (ticket.technicianEmail) checkUser({ email: ticket.technicianEmail }, 'technicien');
    for (const comment of [...(ticket.comments ?? []), ...(ticket.block?.thread ?? [])]) {
      checkUser({ email: comment.authorEmail, id: comment.authorId }, 'auteur de commentaire');
    }
  }
  for (const notification of notifications) {
    checkUser({ email: notification.userEmail, id: notification.userId }, 'destinataire de notification');
    if (notification.ticketNumber && !jsonTicketNumbers.has(notification.ticketNumber) && !knownTicketNumbers.has(notification.ticketNumber)) {
      throw notFound(`Panne introuvable : FX-${notification.ticketNumber}. Ajoutez-la dans "tickets".`);
    }
  }
}

async function resolveUser({ email, id, context }) {
  const user = email ? await User.findOne({ email }) : id ? await User.findById(id) : null;
  if (!user) {
    throw notFound(
      `Utilisateur introuvable (${context}) : ${email ?? id}. ` +
        'Ajoutez-le dans "users" ou importez-le avant de référencer cette panne.',
    );
  }
  return user;
}

async function resolvePlace({ name, id }) {
  const place = name
    ? await Place.findOne({ name }).collation(COLLATION)
    : id
      ? await Place.findById(id)
      : null;
  if (!place) throw notFound(`Lieu introuvable : ${name ?? id}. Ajoutez-le dans "places".`);
  return place;
}

async function resolveCategory({ name, id }) {
  const category = name
    ? await Category.findOne({ name }).collation(COLLATION)
    : id
      ? await Category.findById(id)
      : null;
  if (!category) throw notFound(`Catégorie introuvable : ${name ?? id}. Ajoutez-la dans "categories".`);
  return category;
}

async function resolveTicket(number) {
  const ticket = await Ticket.findOne({ number });
  if (!ticket) throw notFound(`Panne introuvable : FX-${number}. Ajoutez-la dans "tickets".`);
  return ticket;
}

async function mapComments(comments = []) {
  return Promise.all(
    comments.map(async (comment) => {
      const author = await resolveUser({
        email: comment.authorEmail,
        id: comment.authorId,
        context: 'auteur de commentaire',
      });
      return {
        authorId: String(author._id),
        authorName: comment.authorName ?? author.name,
        authorRole: comment.authorRole ?? author.role,
        text: comment.text,
        ...(comment.createdAt !== undefined ? { createdAt: comment.createdAt } : {}),
      };
    }),
  );
}

async function upsertUsers(users) {
  for (const user of users) {
    const hash = await bcrypt.hash(user.password, BCRYPT_ROUNDS);
    const $set = { name: user.name, email: user.email, role: user.role, passwordHash: hash };
    if (user.specialties !== undefined) $set.specialties = user.specialties;
    if (user.since !== undefined) $set.since = user.since;
    await User.updateOne(
      { email: user.email },
      { $set, $setOnInsert: { refreshTokens: [] } },
      { upsert: true },
    );
  }
}

async function upsertPlaces(places) {
  for (const place of places) {
    const $set = { name: place.name, kind: place.kind };
    if (place.latitude !== undefined) $set.latitude = place.latitude;
    if (place.longitude !== undefined) $set.longitude = place.longitude;
    if (place.rooms !== undefined) {
      $set.rooms = place.rooms.map((room) =>
        typeof room === 'string' ? { name: room, kind: 'Autre' } : { name: room.name, kind: room.kind ?? 'Autre' },
      );
    }
    await Place.updateOne({ name: place.name }, { $set }, { upsert: true, collation: COLLATION });
  }
}

async function upsertCategories(categories) {
  for (const category of categories) {
    const $set = { name: category.name };
    if (category.icon !== undefined) $set.icon = category.icon;
    if (category.art !== undefined) $set.art = category.art;
    if (category.isOther !== undefined) $set.isOther = category.isOther;
    if (category.order !== undefined) $set.order = category.order;
    await Category.updateOne({ name: category.name }, { $set }, { upsert: true, collation: COLLATION });
  }
}

async function upsertTickets(tickets) {
  for (const ticket of tickets) {
    const category = await resolveCategory({ name: ticket.categoryName, id: ticket.categoryId });
    const place = await resolvePlace({ name: ticket.placeName, id: ticket.placeId });
    const reporter = await resolveUser({
      email: ticket.reporterEmail,
      id: ticket.reporterId,
      context: 'demandeur',
    });
    const technician = ticket.technicianEmail
      ? await resolveUser({ email: ticket.technicianEmail, context: 'technicien' })
      : null;
    const comments = await mapComments(ticket.comments ?? []);
    const log = (ticket.log ?? []).map((entry) => ({
      kind: entry.kind,
      text: entry.text,
      who: entry.who ?? '',
      ...(entry.createdAt !== undefined ? { createdAt: entry.createdAt } : {}),
    }));
    const block =
      ticket.block == null
        ? null
        : {
            reason: ticket.block.reason,
            note: ticket.block.note,
            thread: await mapComments(ticket.block.thread ?? []),
          };

    const $set = {
      title: ticket.title,
      description: ticket.description ?? '',
      otherCategory: '',
      category: category._id,
      place: place._id,
      room: ticket.room ?? '',
      priority: ticket.priority ?? 'medium',
      status: ticket.status,
      reporter: reporter._id,
      technician: technician?._id ?? null,
      isPublic: ticket.isPublic ?? true,
      duplicateCount: 0,
      latitude: null,
      longitude: null,
      hasPhoto: false,
      photoUrl: '',
      comments,
      log,
      block,
      closedAt: ticket.closedAt ?? null,
    };
    // Sans date fournie, on laisse le défaut du modèle s'appliquer à l'insertion.
    if (ticket.createdAt !== undefined) $set.createdAt = ticket.createdAt;

    await Ticket.updateOne({ number: ticket.number }, { $set }, { upsert: true });
  }
}

async function upsertNotifications(notifications) {
  for (const notification of notifications) {
    const user = await resolveUser({
      email: notification.userEmail,
      id: notification.userId,
      context: 'destinataire de notification',
    });
    const ticket = notification.ticketNumber
      ? await resolveTicket(notification.ticketNumber)
      : null;
    const $set = { user: user._id, icon: notification.icon, text: notification.text, ticket: ticket?._id ?? null };
    if (notification.unread !== undefined) $set.unread = notification.unread;
    if (notification.createdAt !== undefined) $set.createdAt = notification.createdAt;

    // Appariement stable : même destinataire, même texte, même icône et même panne.
    await Notification.updateOne(
      { user: user._id, icon: notification.icon, text: notification.text, ticket: ticket?._id ?? null },
      { $set },
      { upsert: true },
    );
  }
}

/**
 * Importe des données réelles depuis un objet JSON.
 * Mongoose doit déjà être connecté (le script CLI s'en charge, comme pour seed()).
 */
export async function importData({ data, reset = false } = {}) {
  if (data === undefined || data === null || typeof data !== 'object') {
    throw invalidData({ data: ['Fournissez un objet JSON.'] });
  }
  const parsed = importSchema.safeParse(data);
  if (!parsed.success) throw invalidData(zodIssueDetails(parsed.error));

  const { users = [], places = [], categories = [], tickets = [], notifications = [] } = parsed.data;

  assertUnique(users, (user) => user.email, 'users.email');
  assertUnique(places, (place) => foldName(place.name), 'places.name');
  assertUnique(categories, (category) => foldName(category.name), 'categories.name');
  assertUnique(tickets, (ticket) => ticket.number, 'tickets.number');
  assertUnique(
    notifications,
    (notification) =>
      [notification.userEmail ?? notification.userId, notification.icon, notification.text, notification.ticketNumber ?? ''].join('|'),
    'notifications',
  );

  await preflightReferences({ users, places, categories, tickets, notifications }, reset);

  if (reset) {
    await Promise.all(
      [User, Place, Category, Ticket, Notification, Counter].map((model) => model.deleteMany({})),
    );
  }

  await upsertUsers(users);
  await upsertPlaces(places);
  await upsertCategories(categories);
  await upsertTickets(tickets);
  await upsertNotifications(notifications);

  const highest = await Ticket.findOne().sort({ number: -1 }).select('number').lean();
  // Le hook Ticket incrémente ce compteur : le prochain numéro sera seq + 1.
  await Counter.updateOne(
    { _id: 'ticket_number' },
    { $set: { seq: highest?.number ?? 0 } },
    { upsert: true },
  );

  return {
    users: users.length,
    places: places.length,
    categories: categories.length,
    tickets: tickets.length,
    notifications: notifications.length,
  };
}

function formatError(error) {
  return error?.message ?? String(error);
}

const invokedDirectly =
  Boolean(process.argv[1]) && path.resolve(process.argv[1]) === fileURLToPath(import.meta.url);

if (invokedDirectly) {
  const args = process.argv.slice(2);
  const reset = args.includes('--reset');
  const files = args.filter((arg) => arg !== '--reset');
  const unknownFlags = args.filter((arg) => arg.startsWith('-') && arg !== '--reset');

  if (files.length !== 1 || unknownFlags.length) {
    console.error('Usage : node src/scripts/import-data.js <fichier.json> [--reset]');
    process.exitCode = 1;
  } else {
    let connected = false;
    try {
      let data;
      try {
        data = JSON.parse((await fs.readFile(files[0], 'utf8')).replace(/^\uFEFF/, ''));
      } catch (error) {
        throw new Error(`Fichier ${files[0]} illisible ou JSON invalide : ${error.message}`);
      }
      await mongoose.connect(process.env.MONGODB_URI || 'mongodb://127.0.0.1:27017/fixit');
      connected = true;
      const summary = await importData({ data, reset });
      console.log(
        `Import ${reset ? 'avec reset' : 'idempotent'} terminé : ` +
          `${summary.users} utilisateurs, ${summary.places} lieux, ${summary.categories} catégories, ` +
          `${summary.tickets} pannes, ${summary.notifications} notifications.`,
      );
    } catch (error) {
      console.error(`Échec de l'import : ${formatError(error)}`);
      process.exitCode = 1;
    } finally {
      if (connected) await mongoose.disconnect();
    }
  }
}
