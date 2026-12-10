import { Router } from 'express';
import { requireAuth } from '../../core/auth.js';
import { asyncHandler } from '../../core/asyncHandler.js';
import * as controller from './notifications.controller.js';

export const notificationsRouter = Router();
notificationsRouter.get('/', requireAuth, asyncHandler(controller.list));
notificationsRouter.post('/read-all', requireAuth, asyncHandler(controller.readAll));
notificationsRouter.post('/:id/read', requireAuth, asyncHandler(controller.readOne));
