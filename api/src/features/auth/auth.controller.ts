import type { Request, Response } from 'express';
import * as service from './auth.service.js';
import { toUserDto } from './user.model.js';
import { env } from '../../config/env.js';
import { ApiError } from '../../core/errors.js';

export async function googleAccount(req: Request, res: Response): Promise<void> {
  res.json({ data: await service.oauthLogin('google', req.body) });
}
export async function appleAccount(req: Request, res: Response): Promise<void> {
  res.json({ data: await service.oauthLogin('apple', req.body) });
}
export async function appleAndroidCallback(req: Request, res: Response): Promise<void> {
  if (!env.APPLE_CLIENT_ID || !env.APPLE_ANDROID_PACKAGE) throw new ApiError(503, 'OAUTH_UNAVAILABLE', 'Connexion Apple non configurée.');
  const params = new URLSearchParams();
  for (const key of ['code', 'id_token', 'state', 'user', 'error']) {
    const value = req.body?.[key];
    if (typeof value === 'string' && value.length <= 16384) params.set(key, value);
  }
  if (!params.has('state') || (!params.has('id_token') && !params.has('error'))) throw new ApiError(400, 'INVALID_CALLBACK', 'Réponse Apple invalide.');
  res.set('Cache-Control', 'no-store');
  res.redirect(303, `intent://callback?${params.toString()}#Intent;package=${env.APPLE_ANDROID_PACKAGE};scheme=signinwithapple;end`);
}

export async function registerAccount(req: Request, res: Response): Promise<void> {
  res.status(201).json({ data: await service.register(req.body) });
}
export async function loginAccount(req: Request, res: Response): Promise<void> {
  res.json({ data: await service.login(req.body) });
}
export async function refreshAccount(req: Request, res: Response): Promise<void> {
  res.json({ data: await service.refreshSession(req.body.refreshToken) });
}
export async function logoutAccount(req: Request, res: Response): Promise<void> {
  await service.revokeRefreshToken(req.body.refreshToken);
  res.status(204).end();
}
export async function getAccount(req: Request, res: Response): Promise<void> {
  res.json({ data: toUserDto(req.user) });
}
export async function updateAccount(req: Request, res: Response): Promise<void> {
  res.json({ data: await service.updateProfile(req.user, req.body) });
}

export async function getNotificationPreference(req: Request, res: Response): Promise<void> {
  res.json({ data: { enabled: service.getNotificationPreference(req.user) } });
}

export async function updateNotificationPreference(req: Request, res: Response): Promise<void> {
  res.json({ data: { enabled: await service.updateNotificationPreference(req.user, req.body.enabled) } });
}
