import mongoose, { type Model } from 'mongoose';
import { User } from '../auth/user.model.js';

const notificationSchema = new mongoose.Schema(
  {
    user: { type: mongoose.Schema.Types.ObjectId, ref: 'User', required: true, index: true },
    icon: { type: String, default: 'bell' },
    text: { type: String, required: true },
    ticket: { type: mongoose.Schema.Types.ObjectId, ref: 'Ticket', default: null },
    unread: { type: Boolean, default: true },
    createdAt: { type: Date, default: Date.now },
  },
  { versionKey: false },
);

notificationSchema.index({ user: 1, createdAt: -1, _id: -1 });

export const Notification = mongoose.model('Notification', notificationSchema) as Model<any>;

/** Une seule source de vérité pour créer une notification (également utilisée par les tickets). */
export async function createNotification({ userId, icon, text, ticketId = null }: any): Promise<any> {
  if (!await User.exists({ _id: userId, notificationsEnabled: { $ne: false } })) return null;
  return Notification.create({
    user: userId,
    icon,
    text,
    ticket: ticketId ?? null,
    unread: true,
    createdAt: new Date(),
  });
}

export function toNotificationDto(notification: any): any {
  const createdAt = notification.createdAt instanceof Date
    ? notification.createdAt.toISOString()
    : new Date(notification.createdAt).toISOString();
  return {
    id: notification.id ?? String(notification._id),
    icon: notification.icon ?? 'bell',
    text: notification.text,
    createdAt,
    unread: Boolean(notification.unread),
    ticketId: notification.ticket ? String(notification.ticket._id ?? notification.ticket) : null,
  };
}
