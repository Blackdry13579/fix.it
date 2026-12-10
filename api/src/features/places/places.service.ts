import { isObjectIdParameter } from '../../core/object-id.js';
import { conflict, notFound } from '../../core/errors.js';
import Ticket from '../tickets/ticket.model.js';
import { distance, Place, toPlaceDto } from './place.model.js';

const escapeRegex = (text) => String(text).replace(/[.*+?^${}()|[\]\\]/g, '\\$&');

async function getPlace(id: unknown) {
  if (!isObjectIdParameter(id)) throw notFound('Lieu introuvable.');
  const place = await Place.findById(id);
  if (!place) throw notFound('Lieu introuvable.');
  return place;
}
async function assertNameFree(name, exceptId = null) {
  const filter: any = { name: { $regex: `^${escapeRegex(name)}$`, $options: 'i' } };
  if (exceptId) filter._id = { $ne: exceptId };
  if (await Place.exists(filter)) throw conflict('Ce lieu existe déjà.');
}
async function savePlace(place) {
  try { return await place.save(); }
  catch (error) {
    if (error?.code === 11000) throw conflict('Ce lieu existe déjà.');
    throw error;
  }
}
function getRoom(place, id: unknown) {
  if (!isObjectIdParameter(id)) throw notFound('Salle introuvable.');
  const room = (place.rooms ?? []).find((r) => String(r._id) === String(id));
  if (!room) throw notFound('Salle introuvable.');
  return room;
}
export async function list(skip: number, limit: number) {
  const [places, total] = await Promise.all([
    Place.find().sort({ name: 1, _id: 1 }).skip(skip).limit(limit),
    Place.countDocuments(),
  ]);
  return { items: places.map(toPlaceDto), total };
}
export async function nearest(latitude: number, longitude: number) {
  const positions = await Place.find({ latitude: { $type: 'number' }, longitude: { $type: 'number' } });
  if (positions.length === 0) throw notFound('Aucun lieu enregistré.');
  let closest = null;
  let shortest = Infinity;
  for (const place of positions) {
    const meters = distance(latitude, longitude, place.latitude, place.longitude);
    if (meters < shortest) { shortest = meters; closest = place; }
  }
  return toPlaceDto(closest);
}
export async function create(data: any) {
  await assertNameFree(data.name);
  try { return toPlaceDto(await Place.create(data)); }
  catch (error) {
    if (error?.code === 11000) throw conflict('Ce lieu existe déjà.');
    throw error;
  }
}
export async function update(id: unknown, data: any) {
  const place = await getPlace(id);
  if (data.name !== undefined) await assertNameFree(data.name, place._id);
  Object.assign(place, data);
  return toPlaceDto(await savePlace(place));
}
export async function remove(id: unknown): Promise<void> {
  const place = await getPlace(id);
  await Place.deleteOne({ _id: place._id });
}
export async function addRoom(id: unknown, data: any) {
  const place = await getPlace(id);
  place.rooms.push(data);
  return toPlaceDto(await savePlace(place));
}
export async function updateRoom(id: unknown, roomId: unknown, data: any) {
  const place = await getPlace(id);
  const room = getRoom(place, roomId);
  const previousName = room.name;
  Object.assign(room, data);
  if (data.name !== undefined && data.name !== previousName) {
    await Ticket.updateMany({ place: place._id, room: previousName }, { $set: { room: data.name } });
  }
  return toPlaceDto(await savePlace(place));
}
export async function removeRoom(id: unknown, roomId: unknown): Promise<void> {
  const place = await getPlace(id);
  const room = getRoom(place, roomId);
  place.rooms.pull(room._id);
  await savePlace(place);
}
