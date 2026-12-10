import { Router, urlencoded } from 'express';
import { asyncHandler } from '../../core/asyncHandler.js';
import { requireAuth, requireRole } from '../../core/auth.js';
import { validate } from '../../core/validate.js';
import * as controller from './auth.controller.js';
import { loginSchema, logoutSchema, refreshSchema, registerSchema, updateProfileSchema, notificationPreferenceSchema, oauthSchema } from './auth.schemas.js';

export const authRouter = Router();

authRouter.post('/oauth/google', validate(oauthSchema), asyncHandler(controller.googleAccount));
authRouter.post('/oauth/apple', validate(oauthSchema), asyncHandler(controller.appleAccount));
authRouter.post('/oauth/apple/callback', urlencoded({ extended: false, limit: '32kb' }), asyncHandler(controller.appleAndroidCallback));

authRouter.post(
  '/register',
  validate(registerSchema),
  asyncHandler(controller.registerAccount),
);

authRouter.post(
  '/login',
  validate(loginSchema),
  asyncHandler(controller.loginAccount),
);

authRouter.post(
  '/refresh',
  validate(refreshSchema),
  asyncHandler(controller.refreshAccount),
);

authRouter.post(
  '/logout',
  validate(logoutSchema),
  asyncHandler(controller.logoutAccount),
);

authRouter.get(
  '/me',
  requireAuth,
  asyncHandler(controller.getAccount),
);

// PATCH /users/me : jamais un technicien (règle 7 du README).
export const usersRouter = Router();

usersRouter.get('/me/notifications', requireAuth, asyncHandler(controller.getNotificationPreference));
usersRouter.patch('/me/notifications', requireAuth, validate(notificationPreferenceSchema), asyncHandler(controller.updateNotificationPreference));

usersRouter.patch(
  '/me',
  requireAuth,
  requireRole('reporter', 'manager', 'admin'),
  validate(updateProfileSchema),
  asyncHandler(controller.updateAccount),
);
