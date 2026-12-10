import '../../../../core/result/result.dart';
import '../entities/app_notification.dart';
import '../repositories/notifications_repository.dart';

class GetNotifications {
  const GetNotifications(this._repo);
  final NotificationsRepository _repo;
  Future<Result<List<AppNotification>>> call() => _repo.list();
}

class MarkNotificationRead {
  const MarkNotificationRead(this._repo);
  final NotificationsRepository _repo;
  Future<Result<void>> call(String id) => _repo.markRead(id);
}

class MarkAllNotificationsRead {
  const MarkAllNotificationsRead(this._repo);
  final NotificationsRepository _repo;
  Future<Result<void>> call() => _repo.markAllRead();
}
