import 'package:dio/dio.dart';
import '../../../../core/network/paged_list.dart';

import '../models/notification_model.dart';

class NotificationsRemoteDataSource {
  const NotificationsRemoteDataSource(this._dio);
  final Dio _dio;

  Future<bool> notificationPreference() async {
    final response = await _dio.get<dynamic>('/users/me/notifications');
    return response.data['data']['enabled'] as bool;
  }

  Future<bool> setNotificationPreference(bool enabled) async {
    final response = await _dio.patch<dynamic>(
      '/users/me/notifications',
      data: {'enabled': enabled},
    );
    return response.data['data']['enabled'] as bool;
  }

  Future<List<NotificationModel>> list() async {
    return [
      for (final e in await getAllPages(_dio, '/notifications'))
        NotificationModel.fromJson(e),
    ];
  }

  Future<void> markRead(String id) =>
      _dio.post<dynamic>('/notifications/$id/read');
  Future<void> markAllRead() => _dio.post<dynamic>('/notifications/read-all');
}
