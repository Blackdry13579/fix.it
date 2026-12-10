import mongoose from 'mongoose';
import { app } from './app.js';
import { env } from './config/env.js';
import { ensureInitialAdmin } from './features/auth/bootstrap-admin.js';

async function start() {
  await mongoose.connect(env.MONGODB_URI);
  console.log('[fixit] MongoDB connecté');
  if (env.BOOTSTRAP_ADMIN_EMAIL && env.BOOTSTRAP_ADMIN_PASSWORD) {
    const result = await ensureInitialAdmin(env.BOOTSTRAP_ADMIN_EMAIL, env.BOOTSTRAP_ADMIN_PASSWORD);
    if (result === 'created') console.log('[fixit] Premier administrateur créé.');
  }

  const server = app.listen(env.PORT, () => {
    console.log(`[fixit] API prête sur http://localhost:${env.PORT}/api/v1`);
  });

  const shutdown = async () => {
    server.close(async () => {
      await mongoose.disconnect();
      process.exit(0);
    });
  };
  process.on('SIGINT', shutdown);
  process.on('SIGTERM', shutdown);
}

start().catch((error) => {
  console.error('[fixit] démarrage impossible:', error);
  process.exit(1);
});
