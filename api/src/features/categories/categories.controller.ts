import type { Request, Response } from 'express';
import { pagination, paginationHeaders } from '../../core/pagination.js';
import * as service from './categories.service.js';

export async function listCategories(req: Request, res: Response): Promise<void> {
  const { page, limit, skip } = pagination(req.query);
  const { items, total } = await service.listCategories(skip, limit);
  paginationHeaders(res, page, total);
  res.json({ data: items });
}

export async function createCategory(req: Request, res: Response): Promise<void> {
  res.status(201).json({ data: await service.createCategory(req.body) });
}

export async function updateCategory(req: Request, res: Response): Promise<void> {
  res.json({ data: await service.updateCategory(req.params.id, req.body) });
}

export async function deleteCategory(req: Request, res: Response): Promise<void> {
  await service.deleteCategory(req.params.id);
  res.status(204).end();
}
