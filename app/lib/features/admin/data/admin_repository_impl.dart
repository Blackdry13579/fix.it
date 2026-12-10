import 'package:dio/dio.dart';

import '../../../core/network/error_mapper.dart';
import '../../../core/network/paged_list.dart';
import '../../../core/result/result.dart';
import '../../auth/domain/entities/app_user.dart';
import '../domain/admin_repository.dart';

class AdminRepositoryImpl implements AdminRepository {
  const AdminRepositoryImpl(this._dio);
  final Dio _dio;

  AppUser _user(Map<String, dynamic> data) => AppUser(
    id: data['id'] as String,
    name: data['name'] as String,
    email: data['email'] as String,
    role: UserRole.fromApi(data['role'] as String?),
    specialties: ((data['specialties'] as List?) ?? const []).cast<String>(),
    since: (data['since'] as String?) ?? '',
  );

  @override
  Future<Result<void>> provision({
    required String name,
    required String email,
    required String password,
    required UserRole role,
  }) => guard(() async {
    await _dio.post<dynamic>(
      '/users/provision',
      data: {
        'name': name,
        'email': email,
        'password': password,
        'role': role.api,
      },
    );
  });
  @override
  Future<Result<void>> edit({
    required String id,
    required String name,
    required String email,
    String? newPassword,
  }) => guard(() async {
    await _dio.patch<dynamic>(
      '/users/$id',
      data: {
        'name': name,
        'email': email,
        if (newPassword != null && newPassword.isNotEmpty)
          'newPassword': newPassword,
      },
    );
  });
  @override
  Future<Result<void>> deactivate(String id) => guard(() async {
    await _dio.delete<dynamic>('/users/$id');
  });

  @override
  Future<Result<List<AppUser>>> listUsers() => guard(() async {
    final users = await getAllPages(_dio, '/users');
    return users.map(_user).toList();
  });

  @override
  Future<Result<CreatedManager>> createManager({
    required String name,
    required String email,
  }) => guard(() async {
    final response = await _dio.post<dynamic>(
      '/users/managers',
      data: {'name': name, 'email': email},
    );
    final data =
        (response.data as Map<String, dynamic>)['data'] as Map<String, dynamic>;
    return CreatedManager(
      user: _user(data),
      temporaryPassword: data['temporaryPassword'] as String,
    );
  });

  @override
  Future<Result<void>> updateRole({
    required String userId,
    required UserRole role,
  }) => guard(() async {
    await _dio.post<dynamic>('/users/$userId/role', data: {'role': role.api});
  });
}
