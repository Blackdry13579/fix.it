import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';

import 'mock_models.dart';
import 'mock_store.dart';

/// Remplace le vrai réseau : reçoit la requête Dio, la passe au [MockStore] et
/// renvoie une réponse JSON de la même forme que le vrai backend :
///   succès : { "data": ... }
///   erreur : { "error": { "code", "message", "details" } }
class MockApiAdapter implements HttpClientAdapter {
  MockApiAdapter(
    this.store, {
    this.latency = const Duration(milliseconds: 350),
  });

  final MockStore store;
  final Duration latency;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    if (latency > Duration.zero) await Future<void>.delayed(latency);
    try {
      final body = await _readBody(options, requestStream);
      final header = options.headers['Authorization'];
      final token = header is String && header.startsWith('Bearer ')
          ? header.substring(7)
          : null;
      final res = store.handle(
        method: options.method.toUpperCase(),
        path: options.path,
        query: options.queryParameters,
        body: body,
        token: token,
      );
      return _json(res.status, res.body);
    } on ApiError catch (e) {
      return _json(e.status, {
        'error': {
          'code': e.code,
          'message': e.message,
          'details': e.details ?? <String, dynamic>{},
        },
      });
    }
  }

  Future<Map<String, dynamic>> _readBody(
    RequestOptions o,
    Stream<Uint8List>? stream,
  ) async {
    final d = o.data;
    if (d is Map) return Map<String, dynamic>.from(d);
    if (d is String && d.isNotEmpty) {
      final decoded = jsonDecode(d);
      if (decoded is Map) return Map<String, dynamic>.from(decoded);
    }
    if (stream != null) {
      final bytes = <int>[];
      await for (final chunk in stream) {
        bytes.addAll(chunk);
      }
      if (bytes.isNotEmpty) {
        final decoded = jsonDecode(utf8.decode(bytes));
        if (decoded is Map) return Map<String, dynamic>.from(decoded);
      }
    }
    return <String, dynamic>{};
  }

  ResponseBody _json(int status, Object? body) {
    final text = body == null ? '' : jsonEncode(body);
    return ResponseBody.fromString(
      text,
      status,
      headers: text.isEmpty
          ? <String, List<String>>{}
          : {
              Headers.contentTypeHeader: ['application/json; charset=utf-8'],
            },
    );
  }

  @override
  void close({bool force = false}) {}
}
