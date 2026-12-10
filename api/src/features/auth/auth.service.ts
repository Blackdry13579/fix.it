import bcrypt from 'bcryptjs';
import { randomBytes, createHash } from 'node:crypto';
import { verifyOAuthToken, type OAuthProvider } from './oauth-token.js';
import { OAuthUsedToken } from './oauth-used-token.model.js';
import { signAccessToken, signRefreshToken, verifyRefreshToken, hashRefreshToken, refreshExpiryDate } from '../../core/auth.js';
import { ApiError, emailTaken, invalidCredentials, unauthorized, validationError } from '../../core/errors.js';
import { User, toUserDto } from './user.model.js';

const BCRYPT_ROUNDS = 10;

export function getNotificationPreference(user: any): boolean {
  return user.notificationsEnabled !== false;
}

export async function updateNotificationPreference(user: any, enabled: boolean): Promise<boolean> {
  user.notificationsEnabled = enabled;
  await user.save();
  return user.notificationsEnabled;
}
// Comparaison « factice » pour ne pas révéler l'existence d'un e-mail par le temps de réponse.
const DUMMY_HASH = bcrypt.hashSync('fixit-dummy-password', BCRYPT_ROUNDS);

async function storeRefreshToken(user, token) {
  await User.updateOne(
    { _id: user._id },
    { $push: { refreshTokens: { hash: hashRefreshToken(token), expiresAt: refreshExpiryDate() } } },
  );
}

async function issueSession(user) {
  if (user.disabled) throw invalidCredentials();
  const accessToken = signAccessToken(user.id);
  const refreshToken = signRefreshToken(user.id);
  await storeRefreshToken(user, refreshToken);
  return { user: toUserDto(user), accessToken, refreshToken };
}

/** Un compte externe est identifié par son fournisseur et son subject, jamais lié par e-mail. */
export async function oauthLogin(provider: OAuthProvider, { idToken, nonce, acceptedTerms, name }: { idToken: string; nonce: string; acceptedTerms: boolean; name?: string }) {
  const identity = await verifyOAuthToken(provider, idToken, nonce);
  const field = provider === 'google' ? 'googleSubject' : 'appleSubject';
  await User.init();
  const existing = await User.findOne({ [field]: identity.subject });
  if (!existing) {
    if (!identity.email) throw new ApiError(422, 'OAUTH_EMAIL_REQUIRED', 'Le fournisseur doit partager une adresse e-mail vérifiée.');
    if (!acceptedTerms) throw new ApiError(422, 'TERMS_REQUIRED', 'Acceptez les conditions pour créer un compte.');
    if (await User.exists({ email: identity.email })) throw emailTaken();
  }
  // Index unique persistant : une seule requête peut consommer un même jeton signé.
  // Construire l'index avant utilisation protège aussi le premier démarrage.
  await OAuthUsedToken.init();
  try {
    await OAuthUsedToken.create({ hash: createHash('sha256').update(idToken).digest('hex'), expiresAt: identity.expiresAt });
  } catch (error) {
    if (error?.code === 11000) throw new ApiError(401, 'OAUTH_TOKEN_REPLAYED', 'Cette tentative a déjà été utilisée. Recommencez la connexion.');
    throw error;
  }
  if (existing) return issueSession(existing);
  if (!identity.email) throw new ApiError(422, 'OAUTH_EMAIL_REQUIRED', 'Le fournisseur doit partager une adresse e-mail vérifiée.');
  const displayName = (identity.name || name || identity.email.split('@')[0]).trim().slice(0, 120) || 'Utilisateur';
  try {
    const user = await User.create({
      name: displayName, email: identity.email, [field]: identity.subject,
      passwordHash: await bcrypt.hash(randomBytes(32).toString('base64url'), BCRYPT_ROUNDS),
      role: 'reporter', specialties: [], since: new Date(), refreshTokens: [],
    });
    return await issueSession(user);
  } catch (error) {
    if (error?.code !== 11000) throw error;
    // Deux premières connexions simultanées à la même identité ne doivent pas créer deux comptes.
    const created = await User.findOne({ [field]: identity.subject });
    if (created) return issueSession(created);
    throw emailTaken();
  }
}

/** Inscription : le rôle est TOUJOURS reporter, quel que soit le corps reçu. */
export async function register({ name, email, password }) {
  if (await User.exists({ email })) throw emailTaken();
  try {
    const user = await User.create({
      name,
      email,
      passwordHash: await bcrypt.hash(password, BCRYPT_ROUNDS),
      role: 'reporter',
      specialties: [],
      since: new Date(),
      refreshTokens: [],
    });
    return await issueSession(user);
  } catch (error) {
    if (error?.code === 11000) throw emailTaken();
    throw error;
  }
}

export async function login({ email, password }) {
  const user = await User.findOne({ email }).select('+passwordHash');
  const matches = await bcrypt.compare(password, user?.passwordHash ?? DUMMY_HASH);
  if (!user || user.disabled || !matches) throw invalidCredentials(); // message identique dans les deux cas
  return issueSession(user);
}

/**
 * Rotation atomique : le filtre exige la présence du hash, donc un second usage
 * concurrent du même jeton ne trouve rien et est refusé (401).
 * $pull + $push sur le même tableau sont appliqués en une seule étape $set (pipeline).
 */
export async function refreshSession(token) {
  let payload;
  try {
    payload = verifyRefreshToken(token);
  } catch {
    throw unauthorized();
  }

  const oldHash = hashRefreshToken(token);
  const newToken = signRefreshToken(payload.sub);
  const newEntry = { hash: hashRefreshToken(newToken), expiresAt: refreshExpiryDate() };

  let user;
  try {
    user = await User.findOneAndUpdate(
      {
        _id: payload.sub,
        disabled: { $ne: true },
        'refreshTokens.hash': oldHash,
        'refreshTokens.expiresAt': { $gt: new Date() },
      },
      [
        {
          $set: {
            refreshTokens: {
              $concatArrays: [
                {
                  $filter: {
                    input: '$refreshTokens',
                    as: 'token',
                    cond: { $ne: ['$$token.hash', oldHash] },
                  },
                },
                [newEntry],
              ],
            },
          },
        },
      ],
      { new: true, runValidators: true },
    );
  } catch {
    throw unauthorized();
  }
  if (!user) throw unauthorized();

  return { accessToken: signAccessToken(user.id), refreshToken: newToken };
}

/** Tolérant : jeton inconnu, expiré ou invalide → aucun match, quand même 204. */
export async function revokeRefreshToken(token) {
  if (!token) return;
  const hash = hashRefreshToken(token);
  await User.updateMany({ 'refreshTokens.hash': hash }, { $pull: { refreshTokens: { hash } } });
}

export async function updateProfile(user: any, { name, email, currentPassword, newPassword }: any): Promise<any> {
  const changes: any = {};
  let passwordHash: string | undefined;
  if (newPassword !== undefined) {
    const current = await User.findById(user._id).select('+passwordHash');
    if (!current || !(await bcrypt.compare(currentPassword, current.passwordHash))) {
      throw validationError({ currentPassword: ['Mot de passe actuel incorrect.'] });
    }
    passwordHash = current.passwordHash;
    changes.passwordHash = await bcrypt.hash(newPassword, BCRYPT_ROUNDS);
  }
  if (name !== undefined) changes.name = name;
  if (email !== undefined) {
    if (await User.exists({ email, _id: { $ne: user._id } })) throw emailTaken();
    changes.email = email;
  }
  if (Object.keys(changes).length === 0) return toUserDto(user);
  try {
    const filter: any = { _id: user._id };
    if (passwordHash !== undefined) filter.passwordHash = passwordHash;
    const updated = await User.findOneAndUpdate(filter, { $set: changes }, { new: true, runValidators: true });
    if (!updated) throw validationError({ currentPassword: ['Le mot de passe a changé. Réessayez.'] });
    return toUserDto(updated);
  } catch (error) {
    if ((error as { code?: number })?.code === 11000) throw emailTaken();
    throw error;
  }
}
