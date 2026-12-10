import 'package:dio/dio.dart';

import '../error/failure.dart';
import '../result/result.dart';

/// Exécute [body] et transforme toute exception en [Err].
/// Chaque méthode de repository passe par cette unique fonction.
Future<Result<T>> guard<T>(Future<T> Function() body) async {
  try {
    return Ok(await body());
  } on DioException catch (e) {
    return Err(mapDioException(e));
  } catch (_) {
    return const Err(ServerFailure());
  }
}

/// Traduit une erreur Dio en [Failure].
///
/// L'API répond toujours ses erreurs ainsi :
/// { "error": { "code": "...", "message": "...", "details": { "champ": ["message"] } } }
Failure mapDioException(DioException e) {
  final response = e.response;
  if (response == null) return const NetworkFailure();

  final body = response.data;
  final error = body is Map<String, dynamic> ? body['error'] : null;
  final message = error is Map<String, dynamic>
      ? error['message'] as String?
      : null;

  switch (response.statusCode) {
    case 401:
      return UnauthorizedFailure(message ?? 'Veuillez vous reconnecter.');
    case 403:
      return ForbiddenFailure(
        message ?? 'Vous n’avez pas le droit de faire cela.',
      );
    case 404:
      return NotFoundFailure(message ?? 'Élément introuvable.');
    case 409:
      return ConflictFailure(message ?? 'Action impossible pour le moment.');
    case 422:
      final details = error is Map<String, dynamic> ? error['details'] : null;
      return ValidationFailure(
        message ?? 'Données invalides.',
        fieldErrors: _firstErrorPerField(details),
      );
    default:
      return message == null ? const ServerFailure() : ServerFailure(message);
  }
}

Map<String, String> _firstErrorPerField(Object? details) {
  if (details is! Map<String, dynamic>) return const {};
  return {
    for (final entry in details.entries)
      if (entry.value is List && (entry.value as List).isNotEmpty)
        entry.key: (entry.value as List).first.toString(),
  };
}
