import 'package:equatable/equatable.dart';

class AppNotification extends Equatable {
  const AppNotification({
    required this.id,
    required this.icon,
    required this.text,
    required this.createdAt,
    required this.unread,
    this.ticketId,
  });

  final String id;

  /// Nom d'une icône de l'app (list, alert, users, wrench, check, msg).
  final String icon;
  final String text;
  final DateTime createdAt;
  final bool unread;
  final String? ticketId;

  AppNotification copyWith({bool? unread}) => AppNotification(
    id: id,
    icon: icon,
    text: text,
    createdAt: createdAt,
    unread: unread ?? this.unread,
    ticketId: ticketId,
  );

  @override
  List<Object?> get props => [id, icon, text, createdAt, unread, ticketId];
}
