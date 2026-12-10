import { randomBytes } from 'node:crypto';
import bcrypt from 'bcryptjs';
import { isObjectIdParameter } from '../../core/object-id.js';
import { emailTaken, notFound } from '../../core/errors.js';
import { User, toUserDto } from '../auth/user.model.js';
import Ticket from '../tickets/ticket.model.js';
import { toTicketDto } from '../tickets/dto.js';

export const MAX_ACTIVE = 3;
const ACTIVE_STATUSES = ['assigned', 'in_progress'];
const BCRYPT_ROUNDS = 10;
type Page = { page: number; limit: number; skip: number };

async function ticketCounts(userId) {
  const [activeCount, closedCount] = await Promise.all([
    Ticket.countDocuments({ technician: userId, status: { $in: ACTIVE_STATUSES } }),
    Ticket.countDocuments({ technician: userId, status: 'closed' }),
  ]);
  return { activeCount, closedCount };
}
function toTechnicianDto(user, { activeCount, closedCount }) {
  return { ...toUserDto(user), activeCount, maxActive: MAX_ACTIVE, isAvailable: activeCount < MAX_ACTIVE, closedCount };
}
async function getTechnician(id: unknown) {
  if (!isObjectIdParameter(id)) throw notFound('Technicien introuvable.');
  const user = await User.findById(id);
  if (!user || user.role !== 'technician') throw notFound('Technicien introuvable.');
  return user;
}
export async function list(skip: number, limit: number) {
  const filter = { role: 'technician', disabled: { $ne: true } };
  const [users, total] = await Promise.all([
    User.find(filter).sort({ name: 1, _id: 1 }).skip(skip).limit(limit), User.countDocuments(filter),
  ]);
  const items = await Promise.all(users.map(async (user) => toTechnicianDto(user, await ticketCounts(user._id))));
  return { items, total };
}
export async function detail(id: unknown, viewer: any, currentPage: Page, donePage: Page) {
  const technician = await getTechnician(id);
  if (viewer.role === 'admin') {
    const counts = await ticketCounts(technician._id);
    return {
      technician: toTechnicianDto(technician, counts), current: [], done: [],
      pagination: { current: { page: currentPage.page, limit: currentPage.limit, total: 0 }, done: { page: donePage.page, limit: donePage.limit, total: 0 } },
    };
  }
  const [{ activeCount, closedCount }, current, done] = await Promise.all([
    ticketCounts(technician._id),
    Ticket.find({ technician: technician._id, status: { $in: ACTIVE_STATUSES } })
      .sort({ number: -1, _id: -1 }).skip(currentPage.skip).limit(currentPage.limit)
      .populate('category place reporter technician'),
    Ticket.find({ technician: technician._id, status: 'closed' })
      .sort({ number: -1, _id: -1 }).skip(donePage.skip).limit(donePage.limit)
      .populate('category place reporter technician'),
  ]);
  const toDto = (ticket) => {
    ticket._technicianActiveCount = activeCount;
    return toTicketDto(ticket, viewer, { detail: false });
  };
  return {
    technician: toTechnicianDto(technician, { activeCount, closedCount }),
    current: current.map(toDto), done: done.map(toDto),
    pagination: {
      current: { page: currentPage.page, limit: currentPage.limit, total: activeCount },
      done: { page: donePage.page, limit: donePage.limit, total: closedCount },
    },
  };
}
export async function create(data: any) {
  const { name, email, specialties } = data;
  if (await User.exists({ email })) throw emailTaken();
  const temporaryPassword = randomBytes(12).toString('base64url');
  let user;
  try {
    user = await User.create({ name, email, passwordHash: await bcrypt.hash(temporaryPassword, BCRYPT_ROUNDS),
      role: 'technician', specialties, since: new Date(), refreshTokens: [] });
  } catch (error) {
    if (error?.code === 11000) throw emailTaken();
    throw error;
  }
  return { ...toTechnicianDto(user, { activeCount: 0, closedCount: 0 }), temporaryPassword };
}
