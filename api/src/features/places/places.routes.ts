import { Router } from 'express';
import { requireAuth, requireRole } from '../../core/auth.js';
import { asyncHandler } from '../../core/asyncHandler.js';
import { validate } from '../../core/validate.js';
import { createPlaceSchema, createRoomSchema, updatePlaceSchema, updateRoomSchema } from './places.schemas.js';
import * as controller from './places.controller.js';

export const placesRouter = Router();
placesRouter.get('/', requireAuth, asyncHandler(controller.list));
placesRouter.get('/nearest', requireAuth, asyncHandler(controller.nearest));
placesRouter.post('/', requireAuth, requireRole('manager', 'admin'), validate(createPlaceSchema), asyncHandler(controller.create));
placesRouter.patch('/:id', requireAuth, requireRole('manager', 'admin'), validate(updatePlaceSchema), asyncHandler(controller.update));
placesRouter.delete('/:id', requireAuth, requireRole('manager', 'admin'), asyncHandler(controller.remove));
placesRouter.post('/:id/rooms', requireAuth, requireRole('manager', 'admin'), validate(createRoomSchema), asyncHandler(controller.addRoom));
placesRouter.patch('/:id/rooms/:roomId', requireAuth, requireRole('manager', 'admin'), validate(updateRoomSchema), asyncHandler(controller.updateRoom));
placesRouter.delete('/:id/rooms/:roomId', requireAuth, requireRole('manager', 'admin'), asyncHandler(controller.removeRoom));
