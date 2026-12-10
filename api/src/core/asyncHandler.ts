import type { NextFunction, Request, Response } from 'express';

type Handler = (req: Request, res: Response, next: NextFunction) => unknown;

/** Évite le try/catch dans chaque contrôleur : les promesses rejetées vont à errorHandler. */
export function asyncHandler(handler: Handler) {
  return (req: Request, res: Response, next: NextFunction) =>
    Promise.resolve(handler(req, res, next)).catch(next);
}
