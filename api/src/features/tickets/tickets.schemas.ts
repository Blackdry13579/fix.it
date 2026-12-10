import { z } from 'zod';

export const createTicketSchema = z.object({
  title: z.string({ error: 'Ajoutez un titre court.' }).trim().min(4, 'Ajoutez un titre court.'),
  description: z.string().trim().optional().default(''),
  categoryId: z.string({ error: 'Choisissez le type de panne.' }).trim().min(1, 'Choisissez le type de panne.'),
  otherCategory: z.string().trim().optional().default(''),
  placeId: z.string({ error: 'Choisissez le lieu.' }).trim().min(1, 'Choisissez le lieu.'),
  room: z.string().trim().optional().default(''),
  hasPhoto: z.boolean().optional(),
  photos: z.array(z.string().url()).min(1, 'Ajoutez une photo de la panne.').max(3).default([]),
  latitude: z.number().min(-90).max(90).optional().nullable(),
  longitude: z.number().min(-180).max(180).optional().nullable(),
  isPublic: z.boolean().optional(),
});

const optionalObjectId = z.string().regex(/^[a-fA-F0-9]{24}$/, 'Identifiant invalide.').optional();
const optionalPageParameter = z.string().optional(); // validé et borné par pagination()
export const listTicketsQuerySchema = z.object({
  page: optionalPageParameter,
  limit: optionalPageParameter,
  scope: z.enum(['mine', 'campus']).optional(),
  status: z.enum(['new', 'assigned', 'in_progress', 'closed']).optional(),
  categoryId: optionalObjectId,
  q: z.string().trim().max(200).optional(),
});
export const listDuplicatesQuerySchema = z.object({
  page: optionalPageParameter,
  limit: optionalPageParameter,
  categoryId: optionalObjectId,
  placeId: optionalObjectId,
});

export const assignTicketSchema = z.object({
  technicianId: z.string({ error: 'Choisissez un technicien.' }).trim().min(1, 'Choisissez un technicien.'),
});

export const closeTicketSchema = z.object({
  note: z.string({ error: 'Indiquez ce que vous avez fait.' }).trim().min(1, 'Indiquez ce que vous avez fait.'),
});

export const blockReasons = ['missing_material', 'access', 'skill', 'missing_info', 'safety', 'external'];

export const blockTicketSchema = z.object({
  reason: z.string({ error: 'Choisissez une raison.' }).trim(),
  note: z.string({ error: 'Ajoutez une explication.' }).trim().min(1, 'Ajoutez une explication.'),
});

export const commentSchema = z.object({
  text: z.string({ error: 'Écrivez un message.' }).trim().min(1, 'Écrivez un message.'),
});
