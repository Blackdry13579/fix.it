import { afterAll, afterEach, beforeAll, describe, expect, it } from 'vitest';
import bcrypt from 'bcryptjs';
import { bootstrapFirstAdmin, ensureInitialAdmin } from '../src/features/auth/bootstrap-admin.js';
import { User } from '../src/features/auth/user.model.js';
import { clearTestDb, closeTestDb, connectTestDb, createUser } from './helpers/db.js';

beforeAll(connectTestDb);
afterEach(clearTestDb);
afterAll(closeTestDb);

describe('Initialisation du premier administrateur', () => {
  it('crée le premier administrateur avec un mot de passe haché puis conserve son compte', async () => {
    expect(await ensureInitialAdmin('admin@example.test', 'password-123')).toBe('created');
    const admin = await User.findOne({ email: 'admin@example.test' }).select('+passwordHash');
    expect(admin.role).toBe('admin');
    expect(admin.passwordHash).not.toBe('password-123');
    expect(await bcrypt.compare('password-123', admin.passwordHash)).toBe(true);
    expect(await ensureInitialAdmin('admin@example.test', 'different-password')).toBe('exists');
    const unchanged = await User.findById(admin.id).select('+passwordHash');
    expect(await bcrypt.compare('password-123', unchanged.passwordHash)).toBe(true);
    expect(await User.countDocuments({ role: 'admin' })).toBe(1);
  });

  it('ne transforme pas un compte existant en admin à son insu', async () => {
    await createUser({ name: 'Compte existant', email: 'admin@example.test', password: 'motdepasse', role: 'reporter' });
    await expect(ensureInitialAdmin('admin@example.test', 'password-123')).rejects.toThrow('appartient déjà');
    expect((await User.findOne({ email: 'admin@example.test' })).role).toBe('reporter');
  });

  it('promeut uniquement un compte demandeur existant et refuse un second administrateur', async () => {
    await createUser({ name: 'Première personne', email: 'first@example.test', password: 'motdepasse', role: 'reporter' });
    await createUser({ name: 'Autre personne', email: 'other@example.test', password: 'motdepasse', role: 'reporter' });
    await bootstrapFirstAdmin(' FIRST@example.test ');
    expect((await User.findOne({ email: 'first@example.test' })).role).toBe('admin');
    await expect(bootstrapFirstAdmin('other@example.test')).rejects.toThrow('existe déjà');
    expect((await User.findOne({ email: 'other@example.test' })).role).toBe('reporter');
  });

  it('refuse les adresses inconnues et conserve la possibilité de réessayer', async () => {
    await expect(bootstrapFirstAdmin('absent@example.test')).rejects.toThrow('Aucun compte');
    await createUser({ name: 'Personne existante', email: 'present@example.test', password: 'motdepasse', role: 'reporter' });
    await bootstrapFirstAdmin('present@example.test');
    expect(await User.countDocuments({ role: 'admin' })).toBe(1);
  });

  it('ne promeut qu’un seul compte lors de deux initialisations concurrentes', async () => {
    await createUser({ name: 'Personne une', email: 'one@example.test', password: 'motdepasse', role: 'reporter' });
    await createUser({ name: 'Personne deux', email: 'two@example.test', password: 'motdepasse', role: 'reporter' });
    const attempts = await Promise.allSettled([
      bootstrapFirstAdmin('one@example.test'),
      bootstrapFirstAdmin('two@example.test'),
    ]);
    expect(attempts.filter((attempt) => attempt.status === 'fulfilled')).toHaveLength(1);
    expect(await User.countDocuments({ role: 'admin' })).toBe(1);
  });
});
