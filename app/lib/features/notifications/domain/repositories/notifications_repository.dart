import '../../../../core/result/result.dart';
import '../entities/app_notification.dart';

abstract interface class NotificationsRepository {
  Future<Result<List<AppNotification>>> list();
  Future<Result<void>> markRead(String id);
  Future<Result<void>> markAllRead();
}
