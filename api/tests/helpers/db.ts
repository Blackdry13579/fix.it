import bcrypt from 'bcryptjs';
import mongoose from 'mongoose';
import { MongoMemoryServer } from 'mongodb-memory-server';
import { signAccessToken } from '../../src/core/auth.js';
import { User } from '../../src/features/auth/user.model.js';

let mongod;

/** Démarre MongoDB en mémoire, connecte Mongoose et retourne l'URI. */
export async function connectTestDb() {
  if (mongoose.connection.readyState !== 0) await mongoose.disconnect();
  mongod = await MongoMemoryServer.create();
  const uri = mongod.getUri();
  await mongoose.connect(uri);
  await User.init(); // index unique sur email
  return uri;
}

/** Ferme Mongoose puis le serveur MongoDB mémoire. */
export async function closeTestDb() {
  await mongoose.disconnect();
  if (mongod) {
    await mongod.stop();
    mongod = undefined;
  }
}

/** Vide toutes les collections entre les tests. */
export async function clearTestDb() {
  await Promise.all(Object.values(mongoose.connection.collections).map((collection) => collection.deleteMany({})));
}

/** Crée un User avec mot de passe haché (mot de passe en clair fourni par le test). */
export async function createUser({ name, email, password, role = 'reporter', specialties = [] }) {
  return User.create({
    name,
    email: email.trim().toLowerCase(),
    passwordHash: await bcrypt.hash(password, 10),
    role,
    specialties,
    since: new Date(),
    refreshTokens: [],
  });
}

/** Access token valide, charge utile { sub } uniquement. */
export function signAccess(userId) {
  return signAccessToken(userId);
}
