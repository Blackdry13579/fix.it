import 'package:dio/dio.dart';

import '../models/app_user_model.dart';

/// Une session = la personne + les deux jetons.
class SessionDto {
  const SessionDto({
    required this.user,
    required this.accessToken,
    required this.refreshToken,
  });
  final AppUserModel user;
  final String accessToken;
  final String refreshToken;
}

/// Parle à l'API : /auth/* et /users/me. Ne gère ni les erreurs ni le stockage.
class AuthRemoteDataSource {
  const AuthRemoteDataSource(this._dio);
  final Dio _dio;

  SessionDto _session(Response<dynamic> r) {
    final d = (r.data as Map<String, dynamic>)['data'] as Map<String, dynamic>;
    return SessionDto(
      user: AppUserModel.fromJson(d['user'] as Map<String, dynamic>),
      accessToken: d['accessToken'] as String,
      refreshToken: d['refreshToken'] as String,
    );
  }

  Future<SessionDto> login(String email, String password) async => _session(
    await _dio.post<dynamic>(
      '/auth/login',
      data: {'email': email, 'password': password},
    ),
  );

  Future<SessionDto> register(
    String name,
    String email,
    String password,
  ) async => _session(
    await _dio.post<dynamic>(
      '/auth/register',
      data: {'name': name, 'email': email, 'password': password},
    ),
  );

  Future<SessionDto> socialLogin({
    required String provider,
    required String idToken,
    required String nonce,
    required bool acceptedTerms,
    String? name,
  }) async => _session(
    await _dio.post<dynamic>(
      '/auth/oauth/$provider',
      data: {
        'idToken': idToken,
        'nonce': nonce,
        'acceptedTerms': acceptedTerms,
        if (name != null && name.isNotEmpty) 'name': name,
      },
    ),
  );

  Future<AppUserModel> me() async {
    final r = await _dio.get<dynamic>('/auth/me');
    return AppUserModel.fromJson(
      (r.data as Map<String, dynamic>)['data'] as Map<String, dynamic>,
    );
  }

  Future<AppUserModel> updateProfile(
    String name,
    String email, {
    String? currentPassword,
    String? newPassword,
  }) async {
    final r = await _dio.patch<dynamic>(
      '/users/me',
      data: {
        'name': name,
        'email': email,
        if (newPassword != null) 'newPassword': newPassword,
        if (currentPassword != null) 'currentPassword': currentPassword,
      },
    );
    return AppUserModel.fromJson(
      (r.data as Map<String, dynamic>)['data'] as Map<String, dynamic>,
    );
  }

  Future<void> logout(String refreshToken) =>
      _dio.post<dynamic>('/auth/logout', data: {'refreshToken': refreshToken});
}
