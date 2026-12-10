import { createHash } from 'node:crypto';
import jwt, { type JwtPayload } from 'jsonwebtoken';
import type { NextFunction, Request, Response } from 'express';
import { env } from '../config/env.js';
import { unauthorized, forbidden } from './errors.js';
import { User } from '../features/auth/user.model.js';

export const ACCESS_TTL = '15m';
export const REFRESH_TTL = '7d';
const REFRESH_TTL_MS = 7 * 24 * 60 * 60 * 1000;

export interface AccessPayload extends JwtPayload {
  sub: string;
}

/**
 * Access token : charge utile applicative = { sub } uniquement.
 * (`exp` est une claim JWT standard, nécessaire à l'expiration ; ni rôle ni e-mail.)
 * `noTimestamp` évite même la claim `iat` superflue.
 */
export function signAccessToken(userId: string): string {
  return jwt.sign({ sub: String(userId) }, env.JWT_ACCESS_SECRET, {
    expiresIn: ACCESS_TTL,
    noTimestamp: true,
  });
}

export function signRefreshToken(userId: string): string {
  const jti = createHash('sha256')
    .update(String(userId) + Date.now() + Math.random())
    .digest('hex')
    .slice(0, 16);
  return jwt.sign({ sub: String(userId), jti }, env.JWT_REFRESH_SECRET, {
    expiresIn: REFRESH_TTL,
  });
}

export function verifyAccessToken(token: string): AccessPayload {
  const payload = jwt.verify(token, env.JWT_ACCESS_SECRET) as AccessPayload;
  if (!payload || typeof payload.sub !== 'string') throw new Error('Payload invalide');
  return payload;
}

export function verifyRefreshToken(token: string): AccessPayload {
  const payload = jwt.verify(token, env.JWT_REFRESH_SECRET) as AccessPayload;
  if (!payload || typeof payload.sub !== 'string') throw new Error('Payload invalide');
  return payload;
}

/** Les jetons de renouvellement sont à haute entropie : SHA-256 suffit (jamais stockés en clair). */
export function hashRefreshToken(token: string): string {
  return createHash('sha256').update(String(token)).digest('hex');
}

export function refreshExpiryDate(): Date {
  return new Date(Date.now() + REFRESH_TTL_MS);
}

/** Bearer → JWT → utilisateur en DB. Toute autre source d'identité est ignorée. */
export async function requireAuth(req: Request, _res: Response, next: NextFunction) {
  try {
    const header = req.get('authorization') ?? '';
    const match = /^Bearer\s+(.+)$/i.exec(header.trim());
    if (!match) return next(unauthorized());

    const payload = verifyAccessToken(match[1]);
    let user;
    try {
      user = await User.findById(payload.sub);
    } catch {
      return next(unauthorized()); // id invalide (CastError)
    }
    if (!user || user.disabled) return next(unauthorized());

    req.user = user; // seul req.user fait foi, jamais req.body.role / JWT.role
    next();
  } catch {
    next(unauthorized());
  }
}

/** Contrôle le rôle depuis l'utilisateur DB chargé par requireAuth. */
export function requireRole(...roles: string[]) {
  return (req: Request, _res: Response, next: NextFunction) => {
    if (!req.user || !roles.includes(req.user.role)) return next(forbidden());
    next();
  };
}
