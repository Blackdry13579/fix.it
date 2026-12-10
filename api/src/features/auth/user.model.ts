import mongoose, { type Model } from 'mongoose';

const refreshTokenSchema = new mongoose.Schema(
  {
    hash: { type: String, required: true },
    expiresAt: { type: Date, required: true },
  },
  { _id: false },
);

const userSchema = new mongoose.Schema(
  {
    name: { type: String, required: true, trim: true },
    email: { type: String, required: true, unique: true, trim: true, lowercase: true },
    // Jamais sérialisé : select: false + toJSON transform.
    passwordHash: { type: String, required: true, select: false },
    googleSubject: { type: String, unique: true, sparse: true, select: false },
    appleSubject: { type: String, unique: true, sparse: true, select: false },
    role: { type: String, enum: ['reporter', 'technician', 'manager', 'admin'], default: 'reporter' },
    disabled: { type: Boolean, default: false },
    notificationsEnabled: { type: Boolean, default: true },
    specialties: { type: [String], default: [] },
    // Date ISO stockée en DB ; le DTO la formate en « nov. 2026 ».
    since: { type: Date, default: Date.now },
    refreshTokens: { type: [refreshTokenSchema], default: [] },
  },
  { timestamps: true },
);

userSchema.index({ role: 1, name: 1, _id: 1 });
userSchema.index({ name: 1, _id: 1 });

userSchema.set('toJSON', {
  virtuals: true,
  transform(_doc, ret) {
    delete ret._id;
    delete ret.__v;
    delete ret.passwordHash;
    delete ret.refreshTokens;
    delete ret.googleSubject;
    delete ret.appleSubject;
    return ret;
  },
});

export const User = mongoose.model('User', userSchema) as Model<any>;

// Mois abrégés en français : évite de dépendre de l'ICU de Node.
const MONTHS = ['janv.', 'févr.', 'mars', 'avr.', 'mai', 'juin', 'juil.', 'août', 'sept.', 'oct.', 'nov.', 'déc.'];

/** Décision : `since` est une Date en DB, renvoyée en « mois abrégé FR + année » (UTC). */
export function formatSince(value: any): string {
  if (!value) return '';
  const date = value instanceof Date ? value : new Date(value);
  if (Number.isNaN(date.getTime())) return String(value);
  return `${MONTHS[date.getUTCMonth()]} ${date.getUTCFullYear()}`;
}

/** Seule représentation publique d'un utilisateur (identité = DB, jamais JWT). */
export function toUserDto(user: any): any {
  return {
    id: user.id ?? String(user._id),
    name: user.name,
    email: user.email,
    role: user.role,
    specialties: Array.isArray(user.specialties) ? [...user.specialties] : [],
    since: formatSince(user.since),
  };
}
