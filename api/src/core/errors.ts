/** Erreur applicative : toute erreur envoyée au client passe par ici. */
export class ApiError extends Error {
  status: number;
  code: string;
  details: Record<string, string[]>;

  constructor(status: number, code: string, message: string, details: Record<string, string[]> = {}) {
    super(message);
    this.name = 'ApiError';
    this.status = status;
    this.code = code;
    this.details = details;
  }
}

export const unauthorized = () => new ApiError(401, 'UNAUTHORIZED', 'Veuillez vous reconnecter.');
export const invalidCredentials = () => new ApiError(401, 'INVALID_CREDENTIALS', 'E-mail ou mot de passe incorrect.');
export const forbidden = () => new ApiError(403, 'FORBIDDEN', 'Vous n’avez pas le droit de faire cela.');
export const notFound = (message = 'Ressource introuvable.') => new ApiError(404, 'NOT_FOUND', message);
export const emailTaken = () => new ApiError(409, 'EMAIL_TAKEN', 'Cet e-mail a déjà un compte.');
export const conflict = (message = 'Cette action n’est pas possible.') => new ApiError(409, 'CONFLICT', message);
export const validationError = (details: Record<string, string[]> = {}) => new ApiError(422, 'VALIDATION_ERROR', 'Données invalides.', details);
