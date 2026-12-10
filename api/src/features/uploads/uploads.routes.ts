import { Router } from 'express';
import { asyncHandler } from '../../core/asyncHandler.js';
import { requireAuth } from '../../core/auth.js';
import { sign } from './uploads.controller.js';

export const uploadsRouter = Router();
uploadsRouter.use(requireAuth);
uploadsRouter.post('/sign', asyncHandler(sign));
export default uploadsRouter;
