import mongoose from 'mongoose';

// Seul le hash est conservé, et MongoDB supprime l'entrée après expiration.
const schema = new mongoose.Schema({
  hash: { type: String, required: true, unique: true },
  expiresAt: { type: Date, required: true, expires: 0 },
}, { versionKey: false });

export const OAuthUsedToken = mongoose.model('OAuthUsedToken', schema);
