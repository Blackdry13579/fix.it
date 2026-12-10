import type { Request, Response } from 'express';
import { z } from 'zod';
import { validationError } from '../../core/errors.js';
import { zodDetails } from '../../core/validate.js';
import { getStats } from './stats.service.js';

const statsQuerySchema = z.object({
  from: z.string().datetime({ offset: true }).optional(),
  to: z.string().datetime({ offset: true }).optional(),
  all: z.enum(['true']).optional(),
  days: z.string().regex(/^-?\d+$/, 'Indiquez un nombre entier de jours.').transform(Number).pipe(z.number().int().safe()).optional(),
});

/** Valeur demandée (défaut 7), bornée à 1–365 jours. */
export function parseDays(raw: number | undefined): number {
  return Math.min(365, Math.max(1, raw ?? 7));
}

export async function getOverview(req: Request, res: Response): Promise<void> {
  const parsed = statsQuerySchema.safeParse(req.query);
  if (!parsed.success) throw validationError(zodDetails(parsed.error));
  const { from, to, all, days } = parsed.data;
  if ((from && !to) || (!from && to) || (from && to && new Date(from) >= new Date(to)) || (all && (from || to)) || (days !== undefined && (from || to || all))) {
    throw validationError({ period: ['Indiquez une période valide.'] });
  }
  res.json({ data: await getStats(parseDays(days), from && to ? { from: new Date(from), to: new Date(to) } : all ? { all: true } : undefined) });
}
