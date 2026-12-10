import { Router } from 'express';
import { z } from 'zod';
import { requireAuth, requireRole } from '../../core/auth.js';
import { asyncHandler } from '../../core/asyncHandler.js';
import { validate } from '../../core/validate.js';
import * as controller from './users.controller.js';

export const usersRouter = Router();
const roleSchema = z.object({ role: z.enum(['reporter', 'technician', 'manager'], { error: 'Rôle invalide.' }) });
const createManagerSchema = z.object({
  name: z.string({ error: 'Entrez le nom complet.' }).trim().min(3, 'Entrez le nom complet.'),
  email: z.string({ error: 'Entrez une adresse e-mail valide.' }).trim().toLowerCase().regex(/^[^\s@]+@[^\s@]+\.[^\s@]+$/, 'Entrez une adresse e-mail valide.'),
});
const identitySchema = {
  name: z.string().trim().min(3).max(120),
  email: z.string().trim().toLowerCase().regex(/^[^\s@]+@[^\s@]+\.[^\s@]+$/),
};
const provisionSchema = z.object({ ...identitySchema, password: z.string().min(8).max(72), role: z.enum(['manager', 'technician']) });
const editSchema = z.object({ ...identitySchema, newPassword: z.string().min(8).max(72).optional() });
usersRouter.post('/provision', requireAuth, requireRole('admin'), validate(provisionSchema), asyncHandler(controller.provision));
usersRouter.patch('/:id', requireAuth, requireRole('admin'), validate(editSchema), asyncHandler(controller.edit));
usersRouter.delete('/:id', requireAuth, requireRole('admin'), asyncHandler(controller.deactivate));
usersRouter.get('/', requireAuth, requireRole('manager', 'admin'), asyncHandler(controller.list));
usersRouter.post('/managers', requireAuth, requireRole('admin'), validate(createManagerSchema), asyncHandler(controller.createManager));
usersRouter.post('/:id/role', requireAuth, requireRole('admin'), validate(roleSchema), asyncHandler(controller.updateRole));
