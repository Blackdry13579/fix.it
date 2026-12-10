import '../../../../core/network/error_mapper.dart';
import '../../../../core/result/result.dart';
import '../../domain/entities/app_notification.dart';
import '../../domain/repositories/notifications_repository.dart';
import '../datasources/notifications_remote_datasource.dart';

class NotificationsRepositoryImpl implements NotificationsRepository {
  const NotificationsRepositoryImpl(this._remote);
  final NotificationsRemoteDataSource _remote;

  @override
  Future<Result<List<AppNotification>>> list() =>
      guard<List<AppNotification>>(() => _remote.list());

  @override
  Future<Result<void>> markRead(String id) =>
      guard<void>(() => _remote.markRead(id));

  @override
  Future<Result<void>> markAllRead() =>
      guard<void>(() => _remote.markAllRead());
}
