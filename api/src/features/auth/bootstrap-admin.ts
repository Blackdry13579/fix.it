import mongoose from 'mongoose';
import bcrypt from 'bcryptjs';
import { User } from './user.model.js';

/** Promotion locale unique ; aucun accès à cette opération depuis les routes publiques. */
export async function bootstrapFirstAdmin(email: string): Promise<void> {
  const normalized = email.trim().toLowerCase();
  if (!/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(normalized)) {
    throw new Error('Adresse e-mail invalide.');
  }
  const db = mongoose.connection.db;
  if (!db) throw new Error('Base de données non connectée.');
  const lock = db.collection<{ _id: string }>('bootstrap_locks');
  try {
    await lock.insertOne({ _id: 'first_admin' });
  } catch (error: unknown) {
    if ((error as { code?: number })?.code === 11000) {
      throw new Error('Une initialisation est déjà en cours.');
    }
    throw error;
  }
  try {
    if (await User.exists({ role: 'admin' })) {
      throw new Error('Un administrateur existe déjà : cette procédure est désactivée.');
    }
    const updated = await User.updateOne(
      { email: normalized, role: 'reporter' },
      { $set: { role: 'admin' } },
    );
    if (updated.modifiedCount !== 1) {
      throw new Error('Aucun compte demandeur ne correspond à cette adresse.');
    }
  } finally {
    await lock.deleteOne({ _id: 'first_admin' });
  }
}

/** Crée seulement le tout premier admin, sans modifier les comptes existants. */
export async function ensureInitialAdmin(email: string, password: string): Promise<'created' | 'exists'> {
  const normalized = email.trim().toLowerCase();
  if (!/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(normalized) || password.length < 8) {
    throw new Error('Identifiants administrateur initiaux invalides.');
  }
  const db = mongoose.connection.db;
  if (!db) throw new Error('Base de données non connectée.');
  const lock = db.collection<{ _id: string }>('bootstrap_locks');
  try {
    await lock.insertOne({ _id: 'first_admin' });
  } catch (error: unknown) {
    if ((error as { code?: number })?.code === 11000) throw new Error('Une initialisation administrateur est déjà en cours.');
    throw error;
  }
  try {
    if (await User.exists({ role: 'admin' })) return 'exists';
    if (await User.exists({ email: normalized })) {
      throw new Error('L’adresse administrateur initiale appartient déjà à un autre compte.');
    }
    await User.create({ name: 'Administrateur FixIt', email: normalized, role: 'admin', passwordHash: await bcrypt.hash(password, 10), specialties: [], refreshTokens: [] });
    return 'created';
  } finally {
    await lock.deleteOne({ _id: 'first_admin' });
  }
}
