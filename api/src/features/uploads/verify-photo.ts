import { env } from '../../config/env.js';
import { ApiError, validationError } from '../../core/errors.js';

const invalidPhoto = () => validationError({ photo: ['La photo envoyée est introuvable ou invalide.'] });
const unavailable = () => new ApiError(503, 'UPLOADS_UNAVAILABLE', 'Le stockage des photos est indisponible.');

/** Vérifie auprès de Cloudinary l'existence et les métadonnées d'une image.
 * Les identifiants restent exclusivement côté serveur ; l'adresse demandée au
 * fournisseur est construite ici, jamais à partir d'un hôte transmis au client.
 */
export async function verifyPhoto(urlValue: string, userId: string): Promise<void> {
  const { CLOUDINARY_CLOUD_NAME: cloud, CLOUDINARY_API_KEY: key, CLOUDINARY_API_SECRET: secret } = env;
  if (!env.UPLOADS_ENABLED || !cloud || !key || !secret) throw unavailable();

  let url: URL;
  try { url = new URL(urlValue); } catch { throw invalidPhoto(); }
  if (url.protocol !== 'https:' || url.hostname !== 'res.cloudinary.com' || url.port || url.username || url.password || url.search || url.hash) throw invalidPhoto();
  const components = url.pathname.split('/').filter(Boolean);
  if (components[0] !== cloud || components[1] !== 'image' || components[2] !== 'upload') throw invalidPhoto();
  const path = components.slice(3);
  if (/^v\d+$/.test(path[0] ?? '')) path.shift();
  if (path.length !== 3 || path[0] !== 'fixit' || path[1] !== userId) throw invalidPhoto();
  const filename = /^([A-Za-z0-9_-]+)\.(jpg|jpeg|png|webp)$/.exec(path[2]);
  if (!filename) throw invalidPhoto();
  const publicId = `fixit/${userId}/${filename[1]}`;
  const adminUrl = `https://api.cloudinary.com/v1_1/${encodeURIComponent(cloud)}/resources/image/upload/${publicId.split('/').map(encodeURIComponent).join('/')}`;

  let response: Response;
  try {
    response = await fetch(adminUrl, {
      headers: { Authorization: `Basic ${Buffer.from(`${key}:${secret}`).toString('base64')}` },
      redirect: 'error',
      signal: AbortSignal.timeout(5000),
    });
  } catch { throw unavailable(); }
  if (response.status === 404) throw invalidPhoto();
  if (!response.ok) throw unavailable();
  let asset: any;
  try { asset = await response.json(); } catch { throw unavailable(); }
  if (asset.public_id !== publicId || asset.secure_url !== urlValue || asset.resource_type !== 'image' || asset.type !== 'upload' || !['jpg', 'jpeg', 'png', 'webp'].includes(asset.format) || !Number.isSafeInteger(asset.bytes) || asset.bytes <= 0 || asset.bytes > 5 * 1024 * 1024) throw invalidPhoto();
}
