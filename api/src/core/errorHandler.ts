import { ZodError } from 'zod';
import type { NextFunction, Request, Response } from 'express';
import { ApiError } from './errors.js';
import { zodDetails } from './validate.js';

/** Dernier middleware : garantit { error: { code, message, details } } pour toute erreur. */
export function errorHandler(err: any, _req: Request, res: Response, _next: NextFunction) {
  if (res.headersSent) return;

  let error: ApiError;

  if (err instanceof ZodError) {
    error = new ApiError(422, 'VALIDATION_ERROR', 'Données invalides.', zodDetails(err));
  } else if (err?.type === 'entity.too.large' || err?.status === 413) {
    // express.raw / express.json : corps au-delà de la limite configurée
    error = new ApiError(413, 'PAYLOAD_TOO_LARGE', 'Le contenu envoyé est trop volumineux.');
  } else if (err instanceof SyntaxError && 'body' in err) {
    // express.json : corps mal formé
    error = new ApiError(422, 'VALIDATION_ERROR', 'Données invalides.', { body: ['Corps JSON invalide.'] });
  } else if (err?.code === 11000) {
    error = new ApiError(409, 'EMAIL_TAKEN', 'Cet e-mail a déjà un compte.');
  } else if (!(err instanceof ApiError)) {
    console.error('[fixit] erreur inattendue:', err);
    error = new ApiError(500, 'INTERNAL_ERROR', 'Erreur interne du serveur.');
  } else {
    error = err;
  }

  res.status(error.status).json({
    error: {
      code: error.code,
      message: error.message,
      details: error.status === 422 ? error.details ?? {} : {},
    },
  });
}
