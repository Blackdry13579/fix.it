import type { Request } from 'express';

declare global {
  namespace Express {
    interface Request {
      user?: any;
    }
  }
}

export type AuthRequest = Request & { user: any };
