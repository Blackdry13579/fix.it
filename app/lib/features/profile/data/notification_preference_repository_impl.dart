import '../../../core/network/error_mapper.dart';
import '../../../core/result/result.dart';
import '../../notifications/data/datasources/notifications_remote_datasource.dart';
import '../domain/notification_preference_repository.dart';

class NotificationPreferenceRepositoryImpl
    implements NotificationPreferenceRepository {
  const NotificationPreferenceRepositoryImpl(this.remote);
  final NotificationsRemoteDataSource remote;

  @override
  Future<Result<bool>> load() => guard(remote.notificationPreference);

  @override
  Future<Result<bool>> save(bool enabled) =>
      guard(() => remote.setNotificationPreference(enabled));
}
