import { randomBytes } from 'node:crypto';
import { mkdir, writeFile } from 'node:fs/promises';
import path from 'node:path';
import { env } from '../../config/env.js';
import { ApiError } from '../../core/errors.js';

/** Types acceptés et extension de fichier associée. */
const IMAGE_EXTENSIONS: Record<string, string> = {
  'image/jpeg': '.jpg',
  'image/png': '.png',
  'image/webp': '.webp',
};

function startsWith(buffer: Buffer, bytes: number[]): boolean {
  if (buffer.length < bytes.length) return false;
  for (let index = 0; index < bytes.length; index += 1) {
    if (buffer[index] !== bytes[index]) return false;
  }
  return true;
}

/**
 * Détecte le vrai type d'une image via ses magic bytes.
 * On ne se fie jamais au Content-Type annoncé par le client.
 */
export function detectImageType(buffer: Buffer): string | null {
  if (!Buffer.isBuffer(buffer) || buffer.length === 0) return null;

  if (startsWith(buffer, [0xff, 0xd8, 0xff])) return 'image/jpeg';
  if (startsWith(buffer, [0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a])) return 'image/png';

  // WebP : conteneur RIFF avec la signature "WEBP" à l'offset 8.
  if (
    buffer.length >= 12 &&
    buffer.toString('ascii', 0, 4) === 'RIFF' &&
    buffer.toString('ascii', 8, 12) === 'WEBP'
  ) {
    return 'image/webp';
  }

  return null;
}

/** Dossier réel d'écriture : UPLOAD_DIR absolu, sinon relatif au dossier de l'API. */
export function resolveUploadDir(): string {
  const configured = String(env.UPLOAD_DIR ?? '').trim();
  return path.isAbsolute(configured) ? configured : path.resolve(process.cwd(), configured);
}

/** Préfixe public des fichiers (par défaut /uploads), sans slash final. */
export function uploadUrlPrefix(): string {
  const configured = String(env.UPLOADS_URL_PREFIX ?? '/uploads').trim();
  const withLeadingSlash = configured.startsWith('/') ? configured : `/${configured}`;
  return withLeadingSlash.replace(/\/+$/, '') || '/uploads';
}

function uploadsUnavailable(message = 'Le stockage des photos est indisponible.'): ApiError {
  return new ApiError(503, 'UPLOADS_UNAVAILABLE', message);
}

/**
 * Vérifie le fichier puis l'écrit sur disque avec un nom impossible à deviner.
 * Toute erreur de stockage devient un 503 UPLOADS_UNAVAILABLE.
 */
export async function storeImage(buffer: Buffer, declaredType: string): Promise<string> {
  if (!env.UPLOADS_ENABLED) {
    throw uploadsUnavailable('L’envoi de photos est désactivé.');
  }

  const actualType = detectImageType(buffer);
  if (!actualType) {
    throw new ApiError(415, 'UNSUPPORTED_MEDIA_TYPE', 'Choisissez une image JPEG, PNG ou WebP.');
  }
  if (declaredType !== actualType) {
    throw new ApiError(415, 'UNSUPPORTED_MEDIA_TYPE', 'Le contenu du fichier ne correspond pas à son type.');
  }

  const filename = `${randomBytes(16).toString('hex')}${IMAGE_EXTENSIONS[actualType]}`;

  try {
    const directory = resolveUploadDir();
    await mkdir(directory, { recursive: true });
    await writeFile(path.join(directory, filename), buffer, { flag: 'wx' });
  } catch {
    throw uploadsUnavailable();
  }

  return `${uploadUrlPrefix()}/${filename}`;
}
