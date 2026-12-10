import mongoose, { type Model } from 'mongoose';

export const PLACE_KINDS = ['Bâtiment', 'Résidence', 'Restaurant', 'Bibliothèque', 'Extérieur'];
export const ROOM_KINDS = ['Salle de cours', 'Laboratoire', 'Bureau', 'Toilettes', 'Couloir', 'Autre'];

const roomSchema = new mongoose.Schema(
  {
    name: { type: String, required: true, trim: true },
    kind: { type: String, enum: ROOM_KINDS, default: 'Autre' },
  },
  { versionKey: false },
);

const placeSchema = new mongoose.Schema(
  {
    name: { type: String, required: true, trim: true },
    kind: { type: String, enum: PLACE_KINDS, default: 'Bâtiment' },
    latitude: { type: Number },
    longitude: { type: Number },
    rooms: { type: [roomSchema], default: [] },
  },
  { timestamps: true, versionKey: false },
);

// Index unique insensible à la casse, complété par une vérification explicite dans les routes
// pour renvoyer 409 CONFLICT (au lieu du 409 EMAIL_TAKEN générique d'errorHandler).
placeSchema.index({ name: 1 }, { unique: true, collation: { locale: 'fr', strength: 2 } });
placeSchema.index({ name: 1, _id: 1 });

export const Place = mongoose.model('Place', placeSchema) as Model<any>;

export function toRoomDto(room: any): any {
  return {
    id: room.id ?? String(room._id),
    name: room.name,
    kind: room.kind ?? 'Autre',
  };
}

export function toPlaceDto(place: any): any {
  return {
    id: place.id ?? String(place._id),
    name: place.name,
    kind: place.kind ?? 'Bâtiment',
    latitude: place.latitude ?? null,
    longitude: place.longitude ?? null,
    rooms: (place.rooms ?? []).map(toRoomDto),
  };
}

/** Distance en mètres entre deux positions WGS84 (formule de haversine). */
export function distance(lat1: number, lon1: number, lat2: number, lon2: number): number {
  const R = 6371000;
  const rad = (d) => (d * Math.PI) / 180;
  const dLat = rad(lat2 - lat1);
  const dLon = rad(lon2 - lon1);
  const a =
    Math.sin(dLat / 2) ** 2 +
    Math.cos(rad(lat1)) * Math.cos(rad(lat2)) * Math.sin(dLon / 2) ** 2;
  return 2 * R * Math.asin(Math.sqrt(Math.min(1, a)));
}
