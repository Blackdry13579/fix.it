import { z } from 'zod';

const name = z.string({ error: 'Entrez le nom de la catégorie.' })
  .trim()
  .min(1, 'Entrez le nom de la catégorie.');
const icon = z.string({ error: 'Icône invalide.' }).trim().min(1, 'Icône invalide.');
const art = z.string({ error: 'Illustration invalide.' }).trim().min(1, 'Illustration invalide.');

export const createCategorySchema = z.object({
  name,
  icon: icon.default('wrench'),
  art: art.default('generic'),
});

export const updateCategorySchema = z.object({
  name: name.optional(),
  icon: icon.optional(),
  art: art.optional(),
});
