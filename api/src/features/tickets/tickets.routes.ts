import { Router } from 'express';
import { asyncHandler } from '../../core/asyncHandler.js';
import { requireAuth, requireRole } from '../../core/auth.js';
import { validate } from '../../core/validate.js';
import {
  assignTicketSchema,
  blockTicketSchema,
  closeTicketSchema,
  commentSchema,
  createTicketSchema,
} from './tickets.schemas.js';
import * as controller from './tickets.controller.js';

export const ticketsRouter = Router();

ticketsRouter.use(requireAuth, requireRole('reporter', 'technician', 'manager', 'admin'));

ticketsRouter.post(
  '/',
  requireRole('reporter'),
  validate(createTicketSchema),
  asyncHandler(controller.create),
);

ticketsRouter.get(
  '/',
  asyncHandler(controller.list),
);

ticketsRouter.get(
  '/duplicates',
  asyncHandler(controller.duplicates),
);

ticketsRouter.get(
  '/:id',
  asyncHandler(controller.get),
);

ticketsRouter.post(
  '/:id/plusone',
  requireRole('reporter'),
  asyncHandler(controller.plusOneTicket),
);

ticketsRouter.post(
  '/:id/assign',
  requireRole('manager', 'admin'),
  validate(assignTicketSchema),
  asyncHandler(controller.assign),
);

ticketsRouter.post(
  '/:id/start',
  requireRole('technician'),
  asyncHandler(controller.start),
);

ticketsRouter.post(
  '/:id/close',
  requireRole('technician'),
  validate(closeTicketSchema),
  asyncHandler(controller.close),
);

ticketsRouter.post(
  '/:id/block',
  requireRole('technician'),
  validate(blockTicketSchema),
  asyncHandler(controller.block),
);

ticketsRouter.post(
  '/:id/unblock',
  requireRole('technician', 'manager', 'admin'),
  asyncHandler(controller.unblock),
);

ticketsRouter.post(
  '/:id/comments',
  validate(commentSchema),
  asyncHandler(controller.comment),
);

ticketsRouter.post(
  '/:id/block/messages',
  validate(commentSchema),
  asyncHandler(controller.blockMessage),
);

export default ticketsRouter;
