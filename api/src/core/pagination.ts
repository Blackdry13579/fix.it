import { z } from 'zod';
import type { Response } from 'express';
import { validationError } from './errors.js';
import { zodDetails } from './validate.js';

const positiveInteger = z.string().regex(/^[1-9]\d*$/, 'Entrez un entier positif.')
  .transform(Number).pipe(z.number().int().max(Number.MAX_SAFE_INTEGER));
const paginationSchema = z.object({
  page: positiveInteger.default(1),
  limit: positiveInteger.pipe(z.number().max(100, 'La limite maximale est 100.')).default(50),
});

export function pagination(query: unknown) {
  const result = paginationSchema.safeParse(query);
  if (!result.success) throw validationError(zodDetails(result.error));
  const { page, limit } = result.data;
  if (!Number.isSafeInteger((page - 1) * limit)) {
    throw validationError({ page: ['Page trop élevée.'] });
  }
  return { page, limit, skip: (page - 1) * limit };
}

export function paginationHeaders(res: Response, page: number, total: number) {
  res.set('X-Page', String(page));
  res.set('X-Total-Count', String(total));
}
