import type { Request, Response } from 'express';
import { signUpload } from './uploads-sign.service.js';

export async function sign(req: Request, res: Response): Promise<void> {
  res.json({ data: signUpload(String(req.user._id)) });
}
