// @ts-nocheck — scripts de données dynamiques, hors surface API typecheckée.

import mongoose from 'mongoose';
import { MongoMemoryServer } from 'mongodb-memory-server';
import { seed } from './seed.js';

// L'app importe config/env.js, qui exige des secrets JWT hors NODE_ENV=test.
// La démo doit fonctionner sans .env : on fournit donc des valeurs locales.
process.env.JWT_ACCESS_SECRET ??= 'dev-demo-access-secret';
process.env.JWT_REFRESH_SECRET ??= 'dev-demo-refresh-secret';

const DEMO_ACCOUNTS = [
  { role: 'reporter', email: 'aminata.ouedraogo@campus.bf' },
  { role: 'technician', email: 'issouf.kabore@campus.bf' },
  { role: 'manager', email: 'salif.traore@campus.bf' },
];

let mongod;
let server;
let shuttingDown = false;

async function shutdown(signal) {
  if (shuttingDown) return;
  shuttingDown = true;
  console.log(`[fixit demo] arrêt demandé (${signal})...`);

  try {
    if (server) {
      await new Promise((resolve) => {
        server.close(() => resolve());
        server.closeAllConnections?.();
      });
    }
    await mongoose.disconnect();
    if (mongod) await mongod.stop();
    console.log('[fixit demo] arrêt terminé.');
    process.exit(0);
  } catch (error) {
    console.error('[fixit demo] erreur pendant l’arrêt :', error);
    process.exit(1);
  }
}

process.on('SIGINT', () => shutdown('SIGINT'));
process.on('SIGTERM', () => shutdown('SIGTERM'));

async function start() {
  mongod = await MongoMemoryServer.create();
  console.log('[fixit demo] MongoDB mémoire démarré.');
  await mongoose.connect(mongod.getUri());

  const summary = await seed();
  console.log(
    `[fixit demo] seed idempotent terminé : ${summary.users} utilisateurs, ` +
      `${summary.places} lieux, ${summary.categories} catégories, ` +
      `${summary.tickets} pannes, ${summary.notifications} notifications. ` +
      `Prochain ticket : FX-${summary.nextTicketNumber}.`,
  );

  // Import dynamique : les secrets ci-dessus doivent exister avant config/env.js.
  const { app } = await import('../app.js');

  const port = process.env.PORT || 3000;
  server = app.listen(port, () => {
    console.log(`[fixit demo] URL de base : http://127.0.0.1:${port}/api/v1`);
    console.log('[fixit demo] Comptes démo (mot de passe : motdepasse) :');
    for (const account of DEMO_ACCOUNTS) {
      console.log(`  - ${account.role.padEnd(11)} : ${account.email}`);
    }
  });

  server.once('error', (error) => {
    console.error('[fixit demo] échec de l’écoute HTTP :', error);
    shutdown('erreur HTTP').catch(() => {});
  });
}

start().catch(async (error) => {
  console.error('[fixit demo] démarrage impossible :', error);
  await shutdown('erreur de démarrage');
});
