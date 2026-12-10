import { z } from 'zod';

// Mêmes messages et mêmes règles que mock_store.dart (_auth).
const EMAIL_RE = /^[^\s@]+@[^\s@]+\.[^\s@]+$/;

const nameSchema = z.string({ error: 'Entrez votre nom complet.' })
  .trim()
  .min(3, 'Entrez votre nom complet.');

const emailSchema = z.string({ error: 'Entrez une adresse e-mail valide.' })
  .trim()
  .toLowerCase()
  .regex(EMAIL_RE, 'Entrez une adresse e-mail valide.');

const passwordSchema = z.string({ error: '8 caractères au minimum.' })
  .min(8, '8 caractères au minimum.');

export const registerSchema = z.object({
  name: nameSchema,
  email: emailSchema,
  password: passwordSchema,
  // Les champs inconnus (dont `role`) sont ignorés par Zod, jamais crus.
});

// Login volontairement sans contrôle de format : évite de révéler si un e-mail existe.
export const loginSchema = z.object({
  email: z.string({ error: 'E-mail ou mot de passe incorrect.' }).trim().toLowerCase(),
  password: z.string({ error: 'E-mail ou mot de passe incorrect.' }),
});

export const refreshSchema = z.object({
  refreshToken: z.string().min(1, 'Jeton de renouvellement requis.'),
});

// Déconnexion tolérante : un jeton inconnu/invalide renvoie quand même 204.
export const logoutSchema = z.object({
  refreshToken: z.string().optional().default(''),
});

export const updateProfileSchema = z.object({
  name: nameSchema.optional(),
  email: emailSchema.optional(),
  currentPassword: z.string().min(1).optional(),
  newPassword: passwordSchema.optional(),
}).refine(value => Boolean(value.currentPassword) === Boolean(value.newPassword), {
  message: 'Le mot de passe actuel est nécessaire pour modifier le mot de passe.', path: ['currentPassword'],
});

export const notificationPreferenceSchema = z.object({ enabled: z.boolean() });

export const oauthSchema = z.object({
  idToken: z.string().min(1).max(16384),
  nonce: z.string().min(32).max(256),
  acceptedTerms: z.boolean().optional().default(false),
  name: z.string().trim().max(120).optional(),
});
