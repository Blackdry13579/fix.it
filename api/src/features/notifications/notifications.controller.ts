import type { Request, Response } from 'express';
import { pagination, paginationHeaders } from '../../core/pagination.js';
import * as service from './notifications.service.js';

export async function list(req: Request, res: Response): Promise<void> {
  const { page, limit, skip } = pagination(req.query);
  const { items, total } = await service.list(req.user._id, skip, limit);
  paginationHeaders(res, page, total);
  res.json({ data: items });
}
export async function readAll(req: Request, res: Response): Promise<void> {
  await service.readAll(req.user._id);
  res.status(204).end();
}
export async function readOne(req: Request, res: Response): Promise<void> {
  await service.readOne(req.user._id, req.params.id);
  res.status(204).end();
}
