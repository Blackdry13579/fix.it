import { isObjectIdParameter } from '../../core/object-id.js';
import { randomBytes } from 'node:crypto';
import bcrypt from 'bcryptjs';
import { conflict, notFound, forbidden, emailTaken } from '../../core/errors.js';
import { User, toUserDto } from '../auth/user.model.js';
import Ticket from '../tickets/ticket.model.js';
import { withTechLock } from '../tickets/tickets.service.js';

export async function list(skip: number, limit: number, actor: any) {
  const filter = { disabled: { $ne: true }, role: { $in: actor.role === 'admin' ? ['reporter', 'technician', 'manager'] : ['reporter', 'technician'] } };
  const [users, total] = await Promise.all([
    User.find(filter).sort({ name: 1, _id: 1 }).skip(skip).limit(limit),
    User.countDocuments(filter),
  ]);
  return { items: users.map(toUserDto), total };
}
export async function updateRole(id: unknown, role: string, actor: any) {
  if (!isObjectIdParameter(id)) throw notFound('Utilisateur introuvable.');
  const user = await User.findById(id);
  if (!user) throw notFound('Utilisateur introuvable.');
  // Le rôle admin n'est jamais modifiable depuis l'API ; seul l'admin gère les responsables.
  if (user.role === 'admin' || (actor.role !== 'admin' && (user.role === 'manager' || role === 'manager'))) throw forbidden();
  if (role === 'technician' && user.role !== 'technician') {
    throw conflict('Un technicien doit avoir un compte créé par un responsable ou un administrateur.');
  }
  if (role !== 'technician' && user.role === 'technician') {
    const activeCount = await Ticket.countDocuments({ technician: user._id, status: { $in: ['assigned', 'in_progress'] } });
    if (activeCount > 0) throw conflict(`${user.name} a encore ${activeCount} intervention(s) active(s). Réaffectez-les d’abord.`);
  }
  user.role = role;
  if (role === 'technician') {
    if (!Array.isArray(user.specialties) || user.specialties.length === 0) user.specialties = ['Général'];
    user.since = new Date();
  }
  await user.save();
  return toUserDto(user);
}

/** Le mot de passe provisoire est retourné une seule fois, jamais stocké en clair. */
export async function createManager({ name, email }: { name: string; email: string }) {
  if (await User.exists({ email })) throw emailTaken();
  const temporaryPassword = randomBytes(18).toString('base64url');
  try {
    const user = await User.create({
      name, email, role: 'manager', passwordHash: await bcrypt.hash(temporaryPassword, 10),
      specialties: [], since: new Date(), refreshTokens: [],
    });
    return { ...toUserDto(user), temporaryPassword };
  } catch (error) {
    if ((error as { code?: number })?.code === 11000) throw emailTaken();
    throw error;
  }
}

export async function provision({name, email, password, role}: {name:string; email:string; password:string; role:'manager'|'technician'}) {
  try {
    const user = await User.create({ name, email, passwordHash: await bcrypt.hash(password, 10), role, specialties: role === 'technician' ? ['Général'] : [], refreshTokens: [] });
    return toUserDto(user);
  } catch (error) {
    if ((error as {code?: number}).code === 11000) throw emailTaken();
    throw error;
  }
}
async function manageable(id: unknown) {
  if (!isObjectIdParameter(id)) throw notFound('Utilisateur introuvable.');
  const user = await User.findById(id);
  if (!user || user.disabled) throw notFound('Utilisateur introuvable.');
  if (user.role === 'admin') throw forbidden();
  return user;
}
export async function edit(id: unknown, data: {name:string; email:string; newPassword?:string}) {
  const user = await manageable(id);
  user.name = data.name; user.email = data.email;
  if (data.newPassword) { user.passwordHash = await bcrypt.hash(data.newPassword, 10); user.refreshTokens = []; }
  try { await user.save(); } catch (error) {
    if ((error as {code?: number}).code === 11000) throw emailTaken();
    throw error;
  }
  return toUserDto(user);
}
export async function deactivate(id: unknown) {
  const user = await manageable(id);
  await withTechLock(user._id, async () => {
    if (user.role === 'technician' && await Ticket.exists({technician:user._id, status:{$in:['assigned','in_progress']}})) {
      throw conflict('Ce technicien a des interventions actives. Réaffectez-les avant de désactiver son compte.');
    }
    user.disabled = true; user.refreshTokens = [];
    await user.save();
  });
}
