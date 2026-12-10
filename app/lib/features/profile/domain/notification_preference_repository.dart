import '../../../core/result/result.dart';

abstract interface class NotificationPreferenceRepository {
  Future<Result<bool>> load();
  Future<Result<bool>> save(bool enabled);
}
