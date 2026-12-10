import type { Request, Response } from 'express';
import { pagination, paginationHeaders } from '../../core/pagination.js';
import * as service from './users.service.js';

export async function list(req: Request, res: Response): Promise<void> {
  const { page, limit, skip } = pagination(req.query);
  const { items, total } = await service.list(skip, limit, req.user);
  paginationHeaders(res, page, total);
  res.json({ data: items });
}
export async function updateRole(req: Request, res: Response): Promise<void> {
  res.json({ data: await service.updateRole(req.params.id, req.body.role, req.user) });
}

export async function createManager(req: Request, res: Response): Promise<void> {
  res.status(201).json({ data: await service.createManager(req.body) });
}

export async function provision(req: Request, res: Response): Promise<void> {
  res.status(201).json({ data: await service.provision(req.body) });
}
export async function edit(req: Request, res: Response): Promise<void> {
  res.json({ data: await service.edit(req.params.id, req.body) });
}
export async function deactivate(req: Request, res: Response): Promise<void> {
  await service.deactivate(req.params.id);
  res.status(204).end();
}
