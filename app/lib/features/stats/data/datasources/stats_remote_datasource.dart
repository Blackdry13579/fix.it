import 'package:dio/dio.dart';

import '../models/stats_model.dart';

class StatsRemoteDataSource {
  const StatsRemoteDataSource(this._dio);
  final Dio _dio;

  Future<StatsModel> loadPeriod({DateTime? start, DateTime? end}) async {
    final response = await _dio.get<dynamic>(
      '/stats',
      queryParameters: start == null
          ? {'all': 'true'}
          : {
              'from': start.toUtc().toIso8601String(),
              'to': end!.toUtc().toIso8601String(),
            },
    );
    return StatsModel.fromJson(
      (response.data as Map<String, dynamic>)['data'] as Map<String, dynamic>,
    );
  }

  Future<StatsModel> load(int days) async {
    final r = await _dio.get<dynamic>(
      '/stats',
      queryParameters: {'days': days},
    );
    return StatsModel.fromJson(
      (r.data as Map<String, dynamic>)['data'] as Map<String, dynamic>,
    );
  }
}
