import { Router } from 'express';
import { asyncHandler } from '../../core/asyncHandler.js';
import { requireAuth, requireRole } from '../../core/auth.js';
import { getOverview } from './stats.controller.js';

export const statsRouter = Router();
statsRouter.get('/', requireAuth, requireRole('manager', 'admin'), asyncHandler(getOverview));
