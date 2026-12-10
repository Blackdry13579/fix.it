import { createHash } from 'node:crypto';
import { env } from '../../config/env.js';
import { ApiError } from '../../core/errors.js';

export function signUpload(userId: string) {
  const { CLOUDINARY_CLOUD_NAME: cloudName, CLOUDINARY_API_KEY: apiKey, CLOUDINARY_API_SECRET: secret } = env;
  if (!env.UPLOADS_ENABLED || !cloudName || !apiKey || !secret) {
    throw new ApiError(503, 'UPLOADS_UNAVAILABLE', 'Le stockage des photos est indisponible.');
  }
  const folder = `fixit/${userId}`;
  const timestamp = Math.floor(Date.now() / 1000);
  const signature = createHash('sha1').update(`folder=${folder}&timestamp=${timestamp}${secret}`).digest('hex');
  return { uploadUrl: `https://api.cloudinary.com/v1_1/${encodeURIComponent(cloudName)}/image/upload`, cloudName, apiKey, timestamp, signature, folder };
}
