import cors from 'cors';
import express from 'express';
import helmet from 'helmet';
import rateLimit from 'express-rate-limit';
import { env } from './config/env.js';
import { ApiError } from './core/errors.js';
import { errorHandler } from './core/errorHandler.js';
import { authRouter, usersRouter as authUsersRouter } from './features/auth/auth.routes.js';
import { categoriesRouter } from './features/categories/categories.routes.js';
import { notificationsRouter } from './features/notifications/notifications.routes.js';
import { placesRouter } from './features/places/places.routes.js';
import { statsRouter } from './features/stats/stats.routes.js';
import { ticketsRouter } from './features/tickets/tickets.routes.js';
import { uploadsRouter } from './features/uploads/uploads.routes.js';
import { resolveUploadDir, uploadUrlPrefix } from './features/uploads/uploads.service.js';
import { usersRouter } from './features/users/users.routes.js';
import { techniciansRouter } from './features/technicians/technicians.routes.js';

export function createApp() {
  const app = express();

  // En production l'API tourne derrière le proxy de l'hébergeur (Render, Caddy).
  // Sans `trust proxy`, `req.ip` vaut l'IP du proxy : le rate limit de /auth
  // serait alors partagé par tous les utilisateurs et les logs seraient faux.
  if (env.NODE_ENV === 'production') {
    app.set('trust proxy', 1);
  }

  app.disable('x-powered-by');
  app.use(helmet());
  app.use(cors({ origin: process.env.CORS_ORIGIN?.split(',') ?? true, exposedHeaders: ['X-Page', 'X-Total-Count'] }));
  app.use(express.json({ limit: '1mb' }));

  const health = (_req, res) => res.json({ data: { status: 'ok' } });
  app.get('/health', health);

  const api = express.Router();
  api.get('/health', health);

  const authLimiter = rateLimit({
    windowMs: 15 * 60 * 1000,
    limit: 100,
    standardHeaders: 'draft-7',
    legacyHeaders: false,
    message: {
      error: { code: 'RATE_LIMITED', message: 'Trop de tentatives. Réessayez plus tard.', details: {} },
    },
  });
  api.use('/auth', authLimiter, authRouter);
  // Les deux routeurs users coexistent : PATCH /me (profil) puis GET / et
  // POST /:id/role (rôles). Express passe au suivant si aucune route ne matche.
  api.use('/users', authUsersRouter);
  api.use('/users', usersRouter);
  api.use('/tickets', ticketsRouter);
  api.use('/places', placesRouter);
  api.use('/categories', categoriesRouter);
  api.use('/technicians', techniciansRouter);
  api.use('/notifications', notificationsRouter);
  api.use('/stats', statsRouter);
  api.use('/uploads', uploadsRouter);

  app.use('/api/v1', api);

  // Fichiers photo servis en statique, sans index ni liste de répertoire.
  // CORP cross-origin : l'app Flutter web peut afficher les images d'un autre port.
  app.use(
    uploadUrlPrefix(),
    express.static(resolveUploadDir(), {
      index: false,
      dotfiles: 'deny',
      setHeaders: (res) => res.setHeader('Cross-Origin-Resource-Policy', 'cross-origin'),
    }),
  );

  app.use((_req, _res, next) => next(new ApiError(404, 'NOT_FOUND', 'Route introuvable.')));
  app.use(errorHandler);

  return app;
}

export const app = createApp();
