import express from 'express';
import { createHash } from 'node:crypto';
import request from 'supertest';
import { afterAll, afterEach, beforeAll, describe, expect, it } from 'vitest';
import { env } from '../src/config/env.js';
import { errorHandler } from '../src/core/errorHandler.js';
import { uploadsRouter } from '../src/features/uploads/uploads.routes.js';
import { clearTestDb, closeTestDb, connectTestDb, createUser, signAccess } from './helpers/db.js';

const app = express();
app.use('/uploads', uploadsRouter);
app.use(errorHandler);

beforeAll(connectTestDb);
afterEach(clearTestDb);
afterAll(closeTestDb);

describe('signature de stockage', () => {
  it('exige une authentification', async () => {
    expect((await request(app).post('/uploads/sign')).status).toBe(401);
  });

  it('répond 503 lorsque le stockage n’est pas configuré', async () => {
    env.CLOUDINARY_CLOUD_NAME = undefined;
    env.CLOUDINARY_API_KEY = undefined;
    env.CLOUDINARY_API_SECRET = undefined;
    const user = await createUser({ name: 'Rep', email: 'rep@campus.bf', password: 'motdepasse', role: 'reporter' });
    const res = await request(app).post('/uploads/sign').set('Authorization', `Bearer ${signAccess(user.id)}`);
    expect(res.status).toBe(503);
    expect(res.body.error.code).toBe('UPLOADS_UNAVAILABLE');
  });

  it('signe les paramètres pour le dossier de l’utilisateur sans révéler le secret', async () => {
    env.CLOUDINARY_CLOUD_NAME = 'fixit-test';
    env.CLOUDINARY_API_KEY = 'cle-test';
    env.CLOUDINARY_API_SECRET = 'secret-test';
    const user = await createUser({ name: 'Rep', email: 'rep@campus.bf', password: 'motdepasse', role: 'reporter' });
    const res = await request(app).post('/uploads/sign').set('Authorization', `Bearer ${signAccess(user.id)}`);
    expect(res.status).toBe(200);
    const { folder, timestamp, signature, uploadUrl } = res.body.data;
    expect(folder).toBe(`fixit/${user.id}`);
    expect(uploadUrl).toBe('https://api.cloudinary.com/v1_1/fixit-test/image/upload');
    expect(signature).toBe(createHash('sha1').update(`folder=${folder}&timestamp=${timestamp}secret-test`).digest('hex'));
    expect(JSON.stringify(res.body)).not.toContain('secret-test');
  });
});
