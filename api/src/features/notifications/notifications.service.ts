import { isObjectIdParameter } from '../../core/object-id.js';
import { notFound } from '../../core/errors.js';
import { Notification, toNotificationDto } from './notification.model.js';

export async function list(userId: unknown, skip: number, limit: number) {
  const filter = { user: userId };
  const [items, total] = await Promise.all([
    Notification.find(filter).sort({ createdAt: -1, _id: -1 }).skip(skip).limit(limit),
    Notification.countDocuments(filter),
  ]);
  return { items: items.map(toNotificationDto), total };
}
export async function readAll(userId: unknown): Promise<void> {
  await Notification.updateMany({ user: userId, unread: true }, { $set: { unread: false } });
}
export async function readOne(userId: unknown, id: unknown): Promise<void> {
  if (!isObjectIdParameter(id)) throw notFound('Notification introuvable.');
  const notification = await Notification.findOneAndUpdate(
    { _id: id, user: userId }, { $set: { unread: false } }, { new: true },
  );
  if (!notification) throw notFound('Notification introuvable.');
}
