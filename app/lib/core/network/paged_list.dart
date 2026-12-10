import 'package:dio/dio.dart';

/// Charge toutes les pages d'une liste. Une limite empêche une boucle infinie
/// si un serveur ne respecte pas le contrat de pagination.
Future<List<Map<String, dynamic>>> getAllPages(
  Dio dio,
  String path, {
  Map<String, dynamic> queryParameters = const {},
}) async {
  const pageSize = 100;
  const maxPages = 100;
  final results = <Map<String, dynamic>>[];
  for (var page = 1; page <= maxPages; page++) {
    final response = await dio.get<dynamic>(
      path,
      queryParameters: {...queryParameters, 'page': page, 'limit': pageSize},
    );
    final items = (response.data as Map<String, dynamic>)['data'] as List;
    results.addAll(items.cast<Map<String, dynamic>>());
    final total = int.tryParse(response.headers.value('x-total-count') ?? '');
    if (items.isEmpty && total != null && results.length < total) {
      throw DioException(
        requestOptions: response.requestOptions,
        message: 'La liste reçue est incomplète.',
      );
    }
    if (items.isEmpty ||
        (total != null && results.length >= total) ||
        (total == null && items.length < pageSize)) {
      return results;
    }
  }
  throw DioException(
    requestOptions: RequestOptions(path: path),
    message: 'La liste dépasse la limite de chargement.',
  );
}
