import type { Request, Response } from 'express';
import { paginationHeaders } from '../../core/pagination.js';
import {
  addBlockMessage,
  addComment,
  assignTicket,
  blockTicket,
  closeTicket,
  createTicket,
  getTicket,
  listDuplicates,
  listTickets,
  plusOne,
  startTicket,
  unblockTicket,
} from './tickets.service.js';

export async function create(req: Request, res: Response): Promise<void> {
    const data = await createTicket(req.user, req.body);
    res.status(201).json({ data });
}

export async function list(req: Request, res: Response): Promise<void> {
    const { data, total, page } = await listTickets(req.user, req.query);
    paginationHeaders(res, page, total);
    res.json({ data });
}

export async function duplicates(req: Request, res: Response): Promise<void> {
    const { data, total, page } = await listDuplicates(req.user, req.query);
    paginationHeaders(res, page, total);
    res.json({ data });
}

export async function get(req: Request, res: Response): Promise<void> {
    const data = await getTicket(req.user, req.params.id);
    res.json({ data });
}

export async function plusOneTicket(req: Request, res: Response): Promise<void> {
    const data = await plusOne(req.user, req.params.id);
    res.json({ data });
}

export async function assign(req: Request, res: Response): Promise<void> {
    const data = await assignTicket(req.user, req.params.id, req.body.technicianId);
    res.json({ data });
}

export async function start(req: Request, res: Response): Promise<void> {
    const data = await startTicket(req.user, req.params.id);
    res.json({ data });
}

export async function close(req: Request, res: Response): Promise<void> {
    const data = await closeTicket(req.user, req.params.id, req.body.note);
    res.json({ data });
}

export async function block(req: Request, res: Response): Promise<void> {
    const data = await blockTicket(req.user, req.params.id, req.body.reason, req.body.note);
    res.json({ data });
}

export async function unblock(req: Request, res: Response): Promise<void> {
    const data = await unblockTicket(req.user, req.params.id);
    res.json({ data });
}

export async function comment(req: Request, res: Response): Promise<void> {
    const data = await addComment(req.user, req.params.id, req.body.text);
    res.status(201).json({ data });
}

export async function blockMessage(req: Request, res: Response): Promise<void> {
    const data = await addBlockMessage(req.user, req.params.id, req.body.text);
    res.status(201).json({ data });
}
