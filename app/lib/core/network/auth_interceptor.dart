import 'package:dio/dio.dart';

import '../storage/token_storage.dart';

/// 1. Ajoute `Authorization: Bearer <jeton>` à chaque requête.
/// 2. Quand l'API répond 401, renouvelle les jetons en silence puis rejoue la requête.
///
/// Un [QueuedInterceptor] traite les erreurs une par une : si cinq requêtes
/// échouent en même temps, un seul renouvellement est fait.
class AuthInterceptor extends QueuedInterceptor {
  AuthInterceptor({
    required TokenStorage tokenStorage,
    required Dio plainDio,
    required void Function() onSessionExpired,
  }) : _tokenStorage = tokenStorage,
       _plainDio = plainDio,
       _onSessionExpired = onSessionExpired;

  final TokenStorage _tokenStorage;

  /// Un Dio SANS cet intercepteur, pour renouveler et rejouer.
  final Dio _plainDio;
  final void Function() _onSessionExpired;

  static const _publicPaths = [
    '/auth/login',
    '/auth/register',
    '/auth/oauth/google',
    '/auth/oauth/apple',
    '/auth/refresh',
  ];

  bool _isPublic(RequestOptions options) =>
      _publicPaths.any(options.path.endsWith);

  @override
  Future<void> onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    if (!_isPublic(options)) {
      final token = await _tokenStorage.readAccessToken();
      if (token != null) options.headers['Authorization'] = 'Bearer $token';
    }
    handler.next(options);
  }

  @override
  Future<void> onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    final request = err.requestOptions;
    if (err.response?.statusCode != 401 || _isPublic(request)) {
      return handler.next(err);
    }
    try {
      // Une autre requête a peut-être déjà renouvelé pendant l'attente.
      final sentHeader = request.headers['Authorization'];
      var token = await _tokenStorage.readAccessToken();
      if (token == null || sentHeader == 'Bearer $token') {
        token = await _refreshTokens();
      }
      request.headers['Authorization'] = 'Bearer $token';
      final response = await _plainDio.fetch<dynamic>(request);
      return handler.resolve(response);
    } on DioException catch (e) {
      if (e.response?.statusCode == 401) {
        // Le jeton de renouvellement est invalide aussi : la session est finie.
        await _tokenStorage.clear();
        _onSessionExpired();
      }
      return handler.next(e);
    }
  }

  Future<String> _refreshTokens() async {
    final refresh = await _tokenStorage.readRefreshToken();
    if (refresh == null) {
      throw DioException(
        requestOptions: RequestOptions(path: '/auth/refresh'),
        response: Response<dynamic>(
          requestOptions: RequestOptions(path: '/auth/refresh'),
          statusCode: 401,
        ),
      );
    }
    final response = await _plainDio.post<Map<String, dynamic>>(
      '/auth/refresh',
      data: {'refreshToken': refresh},
    );
    final data = response.data!['data'] as Map<String, dynamic>;
    final access = data['accessToken'] as String;
    await _tokenStorage.save(
      accessToken: access,
      refreshToken: data['refreshToken'] as String,
    );
    return access;
  }
}
