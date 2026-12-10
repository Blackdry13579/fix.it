import { z } from 'zod';
import { PLACE_KINDS, ROOM_KINDS } from './place.model.js';

const name = (message) => z.string({ error: message }).trim().min(1, message);

const placeKind = z.enum(PLACE_KINDS, { error: 'Choisissez un type de lieu valide.' });
const roomKind = z.enum(ROOM_KINDS, { error: 'Choisissez un type de salle valide.' });
const latitude = z.number({ error: 'Latitude invalide.' }).min(-90, 'Latitude invalide.').max(90, 'Latitude invalide.');
const longitude = z.number({ error: 'Longitude invalide.' }).min(-180, 'Longitude invalide.').max(180, 'Longitude invalide.');

export const createPlaceSchema = z.object({
  name: name('Entrez le nom du lieu.'),
  kind: placeKind.default('Bâtiment'),
  latitude: latitude.optional(),
  longitude: longitude.optional(),
});

export const updatePlaceSchema = z.object({
  name: name('Entrez le nom du lieu.').optional(),
  kind: placeKind.optional(),
  latitude: latitude.optional(),
  longitude: longitude.optional(),
});

export const createRoomSchema = z.object({
  name: name('Entrez le nom de la salle.'),
  kind: roomKind.default('Salle de cours'),
});

export const updateRoomSchema = z.object({
  name: name('Entrez le nom de la salle.').optional(),
  kind: roomKind.optional(),
});

const coordinate = (value) => {
  if (value === undefined || value === null || value === '') return undefined;
  const num = typeof value === 'number' ? value : Number(value);
  return Number.isFinite(num) ? num : NaN;
};

/** Flutter envoie `lat`/`lng` ; le contrat documente `latitude`/`longitude`. */
export function normalizeNearestQuery(query) {
  return {
    latitude: coordinate(query.latitude ?? query.lat),
    longitude: coordinate(query.longitude ?? query.lng),
  };
}

export const nearestQuerySchema = z.object({ latitude, longitude });
