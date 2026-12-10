import { z } from 'zod';
import type { NextFunction, Request, Response } from 'express';
import { validationError } from './errors.js';

/** Convertit les fieldErrors de Zod en { champ: [messages] }. */
export function zodDetails(error: z.ZodError): Record<string, string[]> {
  const flattened = z.flattenError(error);
  const details: Record<string, string[]> = {};
  for (const [field, messages] of Object.entries(flattened.fieldErrors)) {
    const list = messages as string[] | undefined;
    if (list?.length) details[field] = list;
  }
  // Erreurs globales (refine sans chemin) : on les expose sous _form.
  if (flattened.formErrors.length) details._form = flattened.formErrors as string[];
  return details;
}

/** Middleware Zod : remplace req[source] par les données validées et transformées. */
export function validate(schema: z.ZodType, source: 'body' | 'query' | 'params' = 'body') {
  return (req: Request, _res: Response, next: NextFunction) => {
    const result = schema.safeParse(req[source]);
    if (!result.success) return next(validationError(zodDetails(result.error)));
    (req as any)[source] = result.data;
    next();
  };
}
