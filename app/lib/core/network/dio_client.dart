import 'package:dio/dio.dart';

import '../config/app_config.dart';
import '../storage/token_storage.dart';
import 'auth_interceptor.dart';
import 'mock/mock_api_adapter.dart';
import 'mock/mock_store.dart';

/// Construit le client HTTP de l'app.
///
/// - [AppConfig.useMock] = true  : les requêtes sont servies par le faux serveur intégré.
/// - [AppConfig.useMock] = false : les requêtes partent vers la vraie API.
Dio createDio({
  required TokenStorage tokenStorage,
  required void Function() onSessionExpired,
  MockStore? mockStore,
  Duration mockLatency = const Duration(milliseconds: 350),
}) {
  if (!AppConfig.useMock) {
    final uri = Uri.tryParse(AppConfig.apiBaseUrl);
    if (uri == null ||
        !['http', 'https'].contains(uri.scheme) ||
        uri.host.isEmpty) {
      throw StateError(
        'Configurez API_BASE_URL avec --dart-define pour utiliser la vraie API.',
      );
    }
  }
  final options = BaseOptions(
    baseUrl: AppConfig.useMock ? 'http://mock.invalid' : AppConfig.apiBaseUrl,
    connectTimeout: const Duration(seconds: 10),
    receiveTimeout: const Duration(seconds: 10),
    headers: {'Accept': 'application/json'},
  );

  final dio = Dio(options);
  final plain = Dio(options);

  if (AppConfig.useMock) {
    final adapter = MockApiAdapter(
      mockStore ?? MockStore(),
      latency: mockLatency,
    );
    dio.httpClientAdapter = adapter;
    plain.httpClientAdapter = adapter;
  }

  dio.interceptors.add(
    AuthInterceptor(
      tokenStorage: tokenStorage,
      plainDio: plain,
      onSessionExpired: onSessionExpired,
    ),
  );
  return dio;
}
