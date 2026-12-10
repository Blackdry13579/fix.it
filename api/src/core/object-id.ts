import { z } from 'zod';
import { Types } from 'mongoose';

/** Identifiant MongoDB accepté dans un paramètre d'URL. */
// Les services réutilisent également ce contrôle avec des ObjectId déjà lus
// en base ; les paramètres HTTP arrivent toujours sous forme de chaînes.
const objectIdSchema = z.union([z.string().regex(/^[a-f\d]{24}$/i), z.instanceof(Types.ObjectId)]);

export function isObjectIdParameter(value: unknown): boolean {
  return objectIdSchema.safeParse(value).success;
}
