import mongoose from 'mongoose';
import { env } from '../config/env.js';
import { bootstrapFirstAdmin } from '../features/auth/bootstrap-admin.js';

const email = process.argv[2];
if (!email || process.argv.length !== 3) {
  console.error('Utilisation : npm run bootstrap-admin -- adresse-email-du-compte');
  process.exitCode = 1;
} else {
  try {
    await mongoose.connect(env.MONGODB_URI);
    await bootstrapFirstAdmin(email);
    console.log('Le compte choisi est maintenant administrateur.');
  } catch (error) {
    console.error(error instanceof Error ? error.message : 'Initialisation impossible.');
    process.exitCode = 1;
  } finally {
    await mongoose.disconnect();
  }
}
