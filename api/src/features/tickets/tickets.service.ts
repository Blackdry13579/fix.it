import mongoose from 'mongoose';
import { pagination } from '../../core/pagination.js';
import { zodDetails } from '../../core/validate.js';
import { isObjectIdParameter } from '../../core/object-id.js';
import { validationError } from '../../core/errors.js';
import { verifyPhoto } from '../uploads/verify-photo.js';
import { ApiError, forbidden, notFound } from '../../core/errors.js';
import { User } from '../auth/user.model.js';
import Ticket from './ticket.model.js';
import { toTicketDto } from './dto.js';
import { blockReasons, listTicketsQuerySchema, listDuplicatesQuerySchema } from './tickets.schemas.js';

const MAX_ACTIVE = 3;
const BLOCK_REASON_LABELS = {
  missing_material: 'Matériel manquant',
  access: 'Accès',
  skill: 'Compétence',
  missing_info: 'Informations manquantes',
  safety: 'Sécurité',
  external: 'Externe',
};

import { createNotification } from '../notifications/notification.model.js';

async function notify(userId, icon, text, ticketId) {
  if (!userId) return;
  try {
    await createNotification({ userId: String(userId), icon, text, ticketId: String(ticketId) });
  } catch {
    // Notifications should not break the main action.
  }
}

async function notifyManagers(icon, text, ticketId) {
  const managers = await User.find({ role: { $in: ['manager', 'admin'] } }).select('_id');
  await Promise.all(managers.map((m) => notify(m._id, icon, text, ticketId)));
}

function idStr(value) {
  if (!value) return '';
  return String(value._id ?? value.id ?? value);
}

function isManagement(user) {
  return user.role === 'manager' || user.role === 'admin';
}

function canSee(user, ticket) {
  if (isManagement(user)) return true;
  if (user.role === 'technician') return idStr(ticket.technician) === idStr(user._id);
  return idStr(ticket.reporter) === idStr(user._id) || Boolean(ticket.isPublic);
}

function ensureVisible(user, ticket) {
  if (!ticket || !canSee(user, ticket)) throw notFound('Panne introuvable.');
}

function isAssignedTech(user, ticket) {
  return user.role === 'technician' && idStr(ticket.technician) === idStr(user._id);
}

function requireAssignedTech(user, ticket) {
  if (!isAssignedTech(user, ticket)) throw forbidden();
}

async function activeCount(technicianId: any, excludeTicketId: any = null): Promise<number> {
  const filter: any = { technician: technicianId, status: { $in: ['assigned', 'in_progress'] } };
  if (excludeTicketId) filter._id = { $ne: excludeTicketId };
  return Ticket.countDocuments(filter);
}

async function attachTechnicianActiveCounts(tickets) {
  const techIds = [...new Set(tickets.map((t) => idStr(t.technician)).filter(Boolean))];
  if (techIds.length === 0) return tickets;
  const counts: Array<[string, number]> = await Promise.all(techIds.map(async (id) => [id, await activeCount(id)] as [string, number]));
  const map = new Map(counts);
  for (const t of tickets) {
    const tid = idStr(t.technician);
    if (tid) t._technicianActiveCount = map.get(tid) ?? 0;
  }
  return tickets;
}

async function populateTicket(ticket) {
  if (!ticket) return ticket;
  await ticket.populate([
    { path: 'category' },
    { path: 'place' },
    { path: 'reporter', select: 'name email role specialties since' },
    { path: 'technician', select: 'name email role specialties since' },
  ]);
  return ticket;
}

async function loadTicket(id) {
  if (!isObjectIdParameter(id)) return null;
  return Ticket.findById(id);
}

async function loadTicketDetail(id) {
  if (!isObjectIdParameter(id)) return null;
  const ticket = await Ticket.findById(id);
  if (!ticket) return null;
  await populateTicket(ticket);
  if (ticket.technician) ticket._technicianActiveCount = await activeCount(ticket.technician._id ?? ticket.technician);
  return ticket;
}

function ticketDto(ticket: any, viewer: any, options?: any): any {
  return toTicketDto(ticket, viewer, options);
}

export async function createTicket(user: any, body: any): Promise<any> {
  const title = String(body.title ?? '').trim();
  const description = String(body.description ?? '').trim() || 'Pas d’explication.';
  const categoryId = String(body.categoryId ?? '').trim();
  const placeId = String(body.placeId ?? '').trim();
  const otherCategory = String(body.otherCategory ?? '').trim();
  const room = String(body.room ?? '').trim();
  const photos: string[] = body.photos ?? [];

  const errors: any = {};
  if (title.length < 4) errors.title = ['Ajoutez un titre court.'];
  if (!categoryId) errors.categoryId = ['Choisissez le type de panne.'];
  if (!placeId) errors.placeId = ['Choisissez le lieu.'];
  if (!photos.length || photos.length > 3) errors.photo = ['Ajoutez entre une et trois photos de la panne.'];

  const Category = mongoose.models.Category;
  const Place = mongoose.models.Place;
  let category = null;
  let place = null;
  if (categoryId) {
    if (!mongoose.isValidObjectId(categoryId)) errors.categoryId = ['Choisissez le type de panne.'];
    else if (Category) category = await Category.findById(categoryId);
  }
  if (placeId) {
    if (!mongoose.isValidObjectId(placeId)) errors.placeId = ['Choisissez le lieu.'];
    else if (Place) place = await Place.findById(placeId);
  }
  if (categoryId && !errors.categoryId && Category && !category) errors.categoryId = ['Choisissez le type de panne.'];
  if (placeId && !errors.placeId && Place && !place) errors.placeId = ['Choisissez le lieu.'];

  const isOther = Boolean(category?.isOther) || categoryId === 'cat_other';
  if (isOther && !otherCategory) errors.otherCategory = ['Indiquez quelle est la panne.'];
  if (Object.keys(errors).length) throw new ApiError(422, 'VALIDATION_ERROR', 'Données invalides.', errors);

  await Promise.all(photos.map((photo) => verifyPhoto(photo, String(user._id))));

  const ticket = await Ticket.create({
    title,
    description,
    category: categoryId,
    otherCategory: isOther ? otherCategory : '',
    place: placeId,
    room,
    priority: 'medium',
    status: 'new',
    reporter: user._id,
    technician: null,
    isPublic: body.isPublic !== false,
    duplicateCount: 0,
    latitude: body.latitude ?? null,
    longitude: body.longitude ?? null,
    hasPhoto: true,
    photoUrl: photos[0] ?? '',
    photos,
    comments: [],
    log: [{ kind: 'new', text: 'Signalement envoyé', who: user.name, createdAt: new Date() }],
    block: null,
    closedAt: null,
    createdAt: new Date(),
  });

  await populateTicket(ticket);
  await notifyManagers('list', `Nouvelle panne reçue : FX-${ticket.number} ${ticket.title}`, ticket._id);
  return ticketDto(ticket, user, { detail: true });
}

export async function listTickets(user: any, query: any = {}): Promise<any> {
  const validated = listTicketsQuerySchema.safeParse(query);
  if (!validated.success) throw validationError(zodDetails(validated.error));
  query = validated.data;
  const filter: any = {};
  if (isManagement(user)) {
    // all
  } else if (user.role === 'technician') {
    filter.technician = user._id;
  } else {
    filter.$or = [{ reporter: user._id }, { isPublic: true }];
    if (query.scope === 'mine') filter.$or = [{ reporter: user._id }];
    if (query.scope === 'campus') {
      delete filter.$or;
      filter.reporter = { $ne: user._id };
      filter.isPublic = true;
    }
  }

  if (query.status) filter.status = String(query.status);
  if (query.categoryId) filter.category = String(query.categoryId);
  if (query.q) {
    const q = String(query.q).trim();
    if (q) {
      const rx = new RegExp(q.replace(/[.*+?^${}()|[\]\\]/g, '\\$&'), 'i');
      const orSearch: any[] = [{ title: rx }, { description: rx }, { room: rx }, { otherCategory: rx }, { code: rx }];
      // code is derived; search by number if q looks like FX-123 or 123
      const numMatch = q.match(/(?:FX-)?(\d+)/i);
      if (numMatch) orSearch.push({ number: Number(numMatch[1]) });
      // Search by place/category name requires lookup; simple approach: find matching ids.
      const [catIds, placeIds] = await Promise.all([
        mongoose.models.Category ? mongoose.models.Category.find({ name: rx }).select('_id').lean() : [],
        mongoose.models.Place ? mongoose.models.Place.find({ name: rx }).select('_id').lean() : [],
      ]);
      if (catIds.length) orSearch.push({ category: { $in: catIds.map((c) => c._id) } });
      if (placeIds.length) orSearch.push({ place: { $in: placeIds.map((p) => p._id) } });
      if (filter.$and) filter.$and.push({ $or: orSearch });
      else filter.$and = [{ $or: orSearch }];
    }
  }

  const { page, limit, skip } = pagination(query);
  const total = await Ticket.countDocuments(filter);
  const qy = Ticket.find(filter).sort({ number: -1, _id: -1 }).skip(skip).limit(limit);
  const tickets = await qy.populate([
    { path: 'category' },
    { path: 'place' },
    { path: 'reporter', select: 'name email role specialties since' },
    { path: 'technician', select: 'name email role specialties since' },
  ]);
  await attachTechnicianActiveCounts(tickets);
  const data = tickets.map((t) => ticketDto(t, user));
  return { data, total, page, paged: true };
}

export async function listDuplicates(user: any, query: any = {}): Promise<any> {
  const validated = listDuplicatesQuerySchema.safeParse(query);
  if (!validated.success) throw validationError(zodDetails(validated.error));
  query = validated.data;
  const { page, limit, skip } = pagination(query);
  const categoryId = String(query.categoryId ?? '');
  const placeId = String(query.placeId ?? '');
  const filter: any = { status: { $ne: 'closed' }, isPublic: true };
  if (categoryId) filter.category = categoryId;
  if (placeId) filter.place = placeId;
  if (user.role === 'technician') filter.technician = user._id;
  const total = await Ticket.countDocuments(filter);
  const tickets = await Ticket.find(filter).sort({ number: -1, _id: -1 }).skip(skip).limit(limit).populate([
    { path: 'category' },
    { path: 'place' },
    { path: 'reporter', select: 'name email role specialties since' },
    { path: 'technician', select: 'name email role specialties since' },
  ]);
  const visible = tickets.filter((t) => canSee(user, t));
  await attachTechnicianActiveCounts(visible);
  return { data: visible.map((t) => ticketDto(t, user)), total, page };
}

export async function getTicket(user: any, id: any): Promise<any> {
  const ticket = await loadTicketDetail(id);
  ensureVisible(user, ticket);
  return ticketDto(ticket, user, { detail: true });
}

export async function plusOne(user, id) {
  const ticket = await loadTicketDetail(id);
  ensureVisible(user, ticket);
  if (user.role !== 'reporter') throw forbidden();
  if (ticket.status === 'closed') throw new ApiError(409, 'CONFLICT', 'Cette panne est déjà clôturée.');
  ticket.duplicateCount = (ticket.duplicateCount ?? 0) + 1;
  await ticket.save();
  await populateTicket(ticket);
  if (ticket.technician) ticket._technicianActiveCount = await activeCount(ticket.technician._id ?? ticket.technician);
  return ticketDto(ticket, user, { detail: true });
}

const techLocks = new Map();
export async function withTechLock(techId, fn) {
  const key = String(techId);
  const prev = techLocks.get(key) ?? Promise.resolve();
  let release;
  const current = new Promise((resolve) => { release = resolve; });
  const queued = prev.then(() => current);
  techLocks.set(key, queued);
  await prev;
  try {
    return await fn();
  } finally {
    release();
    if (techLocks.get(key) === queued) techLocks.delete(key);
  }
}

export async function assignTicket(user, id, technicianId) {
  if (!mongoose.isValidObjectId(technicianId)) throw notFound('Technicien introuvable.');
  const tech = await User.findById(technicianId);
  if (!tech || tech.disabled || tech.role !== 'technician') throw notFound('Technicien introuvable.');

  const ticket = await loadTicket(id);
  if (!ticket) throw notFound('Panne introuvable.');
  // Manager can see all tickets; but ensureVisible is fine
  if (!canSee(user, ticket)) throw notFound('Panne introuvable.');
  if (ticket.status === 'closed') throw new ApiError(409, 'CONFLICT', 'Cette panne est déjà clôturée.');

  const assignToSame = idStr(ticket.technician) === idStr(tech._id);

  await withTechLock(tech._id, async () => {
    const currentTech = await User.findById(tech._id);
    if (!currentTech || currentTech.disabled || currentTech.role !== 'technician') throw notFound('Technicien introuvable.');
    if (!assignToSame) {
      const count = await activeCount(tech._id, ticket._id);
      if (count >= MAX_ACTIVE) {
        throw new ApiError(409, 'TECHNICIAN_BUSY', `${tech.name} a déjà ${MAX_ACTIVE} interventions actives.`);
      }
    }
    const first = !ticket.technician;
    ticket.technician = tech._id;
    if (ticket.status === 'new') ticket.status = 'assigned';
    ticket.log.push({
      kind: 'assigned',
      text: `${first ? 'Affecté' : 'Réaffecté'} à ${tech.name}`,
      who: user.name,
      createdAt: new Date(),
    });
    await ticket.save();
  });

  const detail = await loadTicketDetail(ticket._id);
  await notify(tech._id, 'alert', `Nouvelle intervention affectée : FX-${detail.number} ${detail.title}`, detail._id);
  await notify(detail.reporter?._id ?? detail.reporter, 'users', `FX-${detail.number} a été pris en charge`, detail._id);
  return ticketDto(detail, user, { detail: true });
}

export async function startTicket(user, id) {
  const ticket = await loadTicket(id);
  if (!ticket) throw notFound('Panne introuvable.');
  if (user.role === 'technician' && !isAssignedTech(user, ticket)) throw forbidden();
  if (!canSee(user, ticket)) throw notFound('Panne introuvable.');
  if (ticket.status !== 'assigned') throw new ApiError(409, 'INVALID_TRANSITION', 'Cette panne ne peut pas démarrer.');

  ticket.status = 'in_progress';
  ticket.log.push({ kind: 'in_progress', text: 'Intervention démarrée', who: user.name, createdAt: new Date() });
  await ticket.save();

  const detail = await loadTicketDetail(ticket._id);
  await notify(detail.reporter?._id ?? detail.reporter, 'wrench', `FX-${detail.number} est en cours : l’intervention a commencé`, detail._id);
  await notifyManagers('wrench', `FX-${detail.number} : ${user.name} a commencé l’intervention`, detail._id);
  return ticketDto(detail, user, { detail: true });
}

export async function closeTicket(user, id, note) {
  const ticket = await loadTicket(id);
  if (!ticket) throw notFound('Panne introuvable.');
  if (user.role === 'technician' && !isAssignedTech(user, ticket)) throw forbidden();
  if (!canSee(user, ticket)) throw notFound('Panne introuvable.');
  if (ticket.status !== 'in_progress') throw new ApiError(409, 'INVALID_TRANSITION', 'Cette panne n’est pas en cours.');
  const cleanNote = String(note ?? '').trim();
  if (!cleanNote) throw new ApiError(422, 'VALIDATION_ERROR', 'Données invalides.', { note: ['Indiquez ce que vous avez fait.'] });

  ticket.status = 'closed';
  ticket.closedAt = new Date();
  ticket.block = null;
  ticket.log.push({ kind: 'closed', text: `Intervention clôturée : ${cleanNote}`, who: user.name, createdAt: ticket.closedAt });
  await ticket.save();

  const detail = await loadTicketDetail(ticket._id);
  await notify(detail.reporter?._id ?? detail.reporter, 'check', `FX-${detail.number} est clôturé`, detail._id);
  await notifyManagers('check', `FX-${detail.number} a été clôturé par ${user.name}`, detail._id);
  return ticketDto(detail, user, { detail: true });
}

export async function blockTicket(user: any, id: any, reason: any, note: any): Promise<any> {
  const ticket = await loadTicket(id);
  if (!ticket) throw notFound('Panne introuvable.');
  if (user.role === 'technician' && !isAssignedTech(user, ticket)) throw forbidden();
  if (!canSee(user, ticket)) throw notFound('Panne introuvable.');
  if (ticket.status !== 'in_progress') throw new ApiError(409, 'INVALID_TRANSITION', 'Cette panne n’est pas en cours.');
  if (ticket.block) throw new ApiError(409, 'CONFLICT', 'Un blocage est déjà signalé.');

  const errors: any = {};
  if (!blockReasons.includes(reason)) errors.reason = ['Choisissez une raison.'];
  const cleanNote = String(note ?? '').trim();
  if (!cleanNote) errors.note = ['Ajoutez une explication.'];
  if (Object.keys(errors).length) throw new ApiError(422, 'VALIDATION_ERROR', 'Données invalides.', errors);

  const now = new Date();
  const first = {
    authorId: String(user._id),
    authorName: user.name,
    authorRole: 'technician',
    text: cleanNote,
    createdAt: now,
  };
  ticket.block = { reason, note: cleanNote, thread: [first] };
  ticket.log.push({ kind: 'blocked', text: `Blocage signalé : ${BLOCK_REASON_LABELS[reason]}`, who: user.name, createdAt: now });
  await ticket.save();

  const detail = await loadTicketDetail(ticket._id);
  await notifyManagers('alert', `Blocage sur FX-${detail.number} : ${BLOCK_REASON_LABELS[reason]} (${user.name})`, detail._id);
  return ticketDto(detail, user, { detail: true });
}

export async function unblockTicket(user, id) {
  const ticket = await loadTicket(id);
  if (!ticket) throw notFound('Panne introuvable.');
  const isTech = isAssignedTech(user, ticket);
  if (user.role === 'technician' && !isTech) throw forbidden();
  if (!canSee(user, ticket)) throw notFound('Panne introuvable.');
  if (!isManagement(user) && !isTech) throw forbidden();
  if (!ticket.block) throw new ApiError(409, 'CONFLICT', 'Aucun blocage à lever.');

  ticket.block = null;
  ticket.log.push({ kind: 'unblocked', text: 'Blocage levé', who: user.name, createdAt: new Date() });
  await ticket.save();

  const detail = await loadTicketDetail(ticket._id);
  if (isManagement(user) && detail.technician) {
    await notify(detail.technician._id ?? detail.technician, 'check', `Blocage levé sur FX-${detail.number}`, detail._id);
  } else {
    await notifyManagers('check', `Blocage réglé sur FX-${detail.number}`, detail._id);
  }
  return ticketDto(detail, user, { detail: true });
}

export async function addComment(user, id, text) {
  const ticket = await loadTicket(id);
  if (!ticket) throw notFound('Panne introuvable.');
  if (!canSee(user, ticket)) throw notFound('Panne introuvable.');
  const isOwner = idStr(ticket.reporter) === idStr(user._id);
  const isAssigned = isAssignedTech(user, ticket);
  const participant =
    isManagement(user) ||
    (user.role === 'reporter' && isOwner) ||
    (user.role === 'technician' && isAssigned);
  if (!participant) throw forbidden();

  const cleanText = String(text ?? '').trim();
  if (!cleanText) throw new ApiError(422, 'VALIDATION_ERROR', 'Données invalides.', { text: ['Écrivez un message.'] });

  ticket.comments.push({
    authorId: String(user._id),
    authorName: user.name,
    authorRole: user.role,
    text: cleanText,
    createdAt: new Date(),
  });
  await ticket.save();

  const detail = await loadTicketDetail(ticket._id);
  const msg = `Nouveau message sur FX-${detail.number} : ${detail.title}`;
  const authorId = String(user._id);
  if (!isManagement(user)) await notifyManagers('msg', msg, detail._id);
  const techId = detail.technician ? String(detail.technician._id ?? detail.technician) : null;
  if (techId && techId !== authorId) await notify(techId, 'msg', msg, detail._id);
  const reporterId = String(detail.reporter?._id ?? detail.reporter);
  if (reporterId && reporterId !== authorId) await notify(reporterId, 'msg', msg, detail._id);

  return ticketDto(detail, user, { detail: true });
}

export async function addBlockMessage(user, id, text) {
  const ticket = await loadTicket(id);
  if (!ticket) throw notFound('Panne introuvable.');
  if (!canSee(user, ticket)) throw notFound('Panne introuvable.');
  // Ce fil est interne au responsable et au technicien affecté ; le
  // demandeur conserve l'accès aux commentaires ordinaires du signalement.
  const participant = isManagement(user) || isAssignedTech(user, ticket);
  if (!participant) throw forbidden();
  if (!ticket.block) throw new ApiError(409, 'CONFLICT', 'Aucun blocage en cours.');

  const cleanText = String(text ?? '').trim();
  if (!cleanText) throw new ApiError(422, 'VALIDATION_ERROR', 'Données invalides.', { text: ['Écrivez un message.'] });

  ticket.block.thread.push({
    authorId: String(user._id),
    authorName: user.name,
    authorRole: user.role,
    text: cleanText,
    createdAt: new Date(),
  });
  await ticket.save();

  const detail = await loadTicketDetail(ticket._id);
  const techId = detail.technician ? String(detail.technician._id ?? detail.technician) : null;
  if (isManagement(user) && techId) {
    await notify(techId, 'msg', `Le responsable a répondu sur FX-${detail.number}`, detail._id);
  } else {
    await notifyManagers('msg', `Message de ${user.name} sur le blocage FX-${detail.number}`, detail._id);
  }
  return ticketDto(detail, user, { detail: true });
}
