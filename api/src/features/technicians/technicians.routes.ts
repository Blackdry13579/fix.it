import { Router } from 'express';
import { requireAuth, requireRole } from '../../core/auth.js';
import { asyncHandler } from '../../core/asyncHandler.js';
import { validate } from '../../core/validate.js';
import { createTechnicianSchema } from './technicians.schemas.js';
import * as controller from './technicians.controller.js';

export const techniciansRouter = Router();
techniciansRouter.get('/', requireAuth, requireRole('manager', 'admin'), asyncHandler(controller.list));
techniciansRouter.get('/:id', requireAuth, requireRole('manager', 'admin'), asyncHandler(controller.detail));
techniciansRouter.post('/', requireAuth, requireRole('manager', 'admin'), validate(createTechnicianSchema), asyncHandler(controller.create));
