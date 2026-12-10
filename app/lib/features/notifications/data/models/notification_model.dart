import '../../domain/entities/app_notification.dart';

class NotificationModel extends AppNotification {
  const NotificationModel({
    required super.id,
    required super.icon,
    required super.text,
    required super.createdAt,
    required super.unread,
    super.ticketId,
  });

  factory NotificationModel.fromJson(Map<String, dynamic> j) =>
      NotificationModel(
        id: j['id'] as String,
        icon: (j['icon'] as String?) ?? 'bell',
        text: j['text'] as String,
        createdAt: DateTime.parse(j['createdAt'] as String),
        unread: (j['unread'] as bool?) ?? false,
        ticketId: j['ticketId'] as String?,
      );
}
