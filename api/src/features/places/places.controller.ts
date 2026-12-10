import type { Request, Response } from 'express';
import { notFound } from '../../core/errors.js';
import { pagination, paginationHeaders } from '../../core/pagination.js';
import { nearestQuerySchema, normalizeNearestQuery } from './places.schemas.js';
import * as service from './places.service.js';

export async function list(req: Request, res: Response): Promise<void> {
  const { page, limit, skip } = pagination(req.query);
  const { items, total } = await service.list(skip, limit);
  paginationHeaders(res, page, total);
  res.json({ data: items });
}
export async function nearest(req: Request, res: Response): Promise<void> {
  const parsed = nearestQuerySchema.safeParse(normalizeNearestQuery(req.query));
  if (!parsed.success) throw notFound('Coordonnées invalides.');
  res.json({ data: await service.nearest(parsed.data.latitude, parsed.data.longitude) });
}
export async function create(req: Request, res: Response): Promise<void> {
  res.status(201).json({ data: await service.create(req.body) });
}
export async function update(req: Request, res: Response): Promise<void> {
  res.json({ data: await service.update(req.params.id, req.body) });
}
export async function remove(req: Request, res: Response): Promise<void> {
  await service.remove(req.params.id);
  res.status(204).end();
}
export async function addRoom(req: Request, res: Response): Promise<void> {
  res.status(201).json({ data: await service.addRoom(req.params.id, req.body) });
}
export async function updateRoom(req: Request, res: Response): Promise<void> {
  res.json({ data: await service.updateRoom(req.params.id, req.params.roomId, req.body) });
}
export async function removeRoom(req: Request, res: Response): Promise<void> {
  await service.removeRoom(req.params.id, req.params.roomId);
  res.status(204).end();
}
