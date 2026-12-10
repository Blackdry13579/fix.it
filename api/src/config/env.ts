import 'dotenv/config';
import { fileURLToPath } from 'node:url';
import { z } from 'zod';

const isTest = process.env.NODE_ENV === 'test' || process.env.VITEST === 'true';

// Stockage local par défaut : <api>/uploads (identique en src/ et en dist/).
const defaultUploadDir = fileURLToPath(new URL('../../uploads', import.meta.url));

const schema = z
  .object({
    NODE_ENV: z.enum(['development', 'test', 'production']).default('development'),
    PORT: z.coerce.number().int().positive().default(3000),
    BOOTSTRAP_ADMIN_EMAIL: z.string().email().optional(),
    BOOTSTRAP_ADMIN_PASSWORD: z.string().min(8).optional(),
    MONGODB_URI: z.string().min(1).default('mongodb://127.0.0.1:27017/fixit'),
    JWT_ACCESS_SECRET: z.string().min(1).optional(),
    JWT_REFRESH_SECRET: z.string().min(1).optional(),
    CORS_ORIGIN: z.string().optional(),
    UPLOADS_ENABLED: z
      .enum(['true', 'false'])
      .default('true')
      .transform((value) => value === 'true'),
    UPLOAD_DIR: z.string().min(1).default(defaultUploadDir),
    UPLOADS_URL_PREFIX: z.string().min(1).default('/uploads'),
    CLOUDINARY_CLOUD_NAME: z.string().min(1).optional(),
    CLOUDINARY_API_KEY: z.string().min(1).optional(),
    CLOUDINARY_API_SECRET: z.string().min(1).optional(),
    GOOGLE_CLIENT_ID: z.string().min(1).optional(),
    APPLE_CLIENT_ID: z.string().min(1).optional(),
    APPLE_ANDROID_PACKAGE: z.string().regex(/^[A-Za-z][A-Za-z0-9_]*(\.[A-Za-z][A-Za-z0-9_]*)+$/).optional(),
  })
  .superRefine((value, ctx) => {
    if (Boolean(value.BOOTSTRAP_ADMIN_EMAIL) !== Boolean(value.BOOTSTRAP_ADMIN_PASSWORD)) {
      ctx.addIssue({ code: 'custom', message: 'Les deux paramètres BOOTSTRAP_ADMIN sont nécessaires.' });
    }
    // En test, des secrets déterministes suffisent : pas besoin de .env.
    if (value.NODE_ENV === 'test') return;
    const required = ['JWT_ACCESS_SECRET', 'JWT_REFRESH_SECRET'] as const;
    for (const key of required) {
      if (!value[key]) {
        ctx.addIssue({ code: 'custom', path: [key], message: `${key} est requis.` });
      }
    }
  });

const parsed = schema.safeParse(process.env);

if (!parsed.success) {
  const problems = parsed.error.issues.map((issue) => `${issue.path.join('.')}: ${issue.message}`).join('; ');
  throw new Error(`Configuration invalide : ${problems}`);
}

const data = parsed.data;

/**
 * Les secrets sont optionnels dans le schéma uniquement pour permettre le mode test.
 * En dehors des tests, `superRefine` garantit leur présence.
 */
export const env = {
  ...data,
  JWT_ACCESS_SECRET: data.JWT_ACCESS_SECRET ?? (isTest ? 'test-access-secret' : ''),
  JWT_REFRESH_SECRET: data.JWT_REFRESH_SECRET ?? (isTest ? 'test-refresh-secret' : ''),
};

export type Env = typeof env;
