import { z } from 'zod';

const emailSchema = z.string({ error: 'Entrez une adresse e-mail valide.' })
  .trim().toLowerCase().regex(/^[^\s@]+@[^\s@]+\.[^\s@]+$/, 'Entrez une adresse e-mail valide.');
export const createTechnicianSchema = z.object({
  name: z.string({ error: 'Entrez le nom complet.' }).trim().min(3, 'Entrez le nom complet.'),
  email: emailSchema,
  specialties: z.array(z.string().trim().min(1, 'Choisissez au moins une spécialité.'))
    .min(1, 'Choisissez au moins une spécialité.'),
});
