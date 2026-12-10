import type { Request, Response } from 'express';
import { pagination, paginationHeaders } from '../../core/pagination.js';
import * as service from './technicians.service.js';

export async function list(req: Request, res: Response): Promise<void> {
  const { page, limit, skip } = pagination(req.query);
  const { items, total } = await service.list(skip, limit);
  paginationHeaders(res, page, total);
  res.json({ data: items });
}
export async function detail(req: Request, res: Response): Promise<void> {
  const current = pagination({ page: req.query.currentPage, limit: req.query.limit });
  const done = pagination({ page: req.query.donePage, limit: req.query.limit });
  res.json({ data: await service.detail(req.params.id, req.user, current, done) });
}
export async function create(req: Request, res: Response): Promise<void> {
  res.status(201).json({ data: await service.create(req.body) });
}
