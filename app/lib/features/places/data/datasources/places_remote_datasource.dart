import 'package:dio/dio.dart';
import '../../../../core/network/paged_list.dart';

import '../models/place_model.dart';

class PlacesRemoteDataSource {
  const PlacesRemoteDataSource(this._dio);
  final Dio _dio;

  PlaceModel _one(Response<dynamic> r) => PlaceModel.fromJson(
    (r.data as Map<String, dynamic>)['data'] as Map<String, dynamic>,
  );

  Future<List<PlaceModel>> list() async {
    return [
      for (final e in await getAllPages(_dio, '/places'))
        PlaceModel.fromJson(e),
    ];
  }

  Future<PlaceModel> nearest(double lat, double lng) async => _one(
    await _dio.get<dynamic>(
      '/places/nearest',
      queryParameters: {'lat': lat, 'lng': lng},
    ),
  );

  Future<PlaceModel> create(
    String name,
    String kind, {
    double? latitude,
    double? longitude,
  }) async => _one(
    await _dio.post<dynamic>(
      '/places',
      data: {
        'name': name,
        'kind': kind,
        if (latitude != null) 'latitude': latitude,
        if (longitude != null) 'longitude': longitude,
      },
    ),
  );

  Future<PlaceModel> update(
    String id,
    String name,
    String kind, {
    double? latitude,
    double? longitude,
  }) async => _one(
    await _dio.patch<dynamic>(
      '/places/$id',
      data: {
        'name': name,
        'kind': kind,
        if (latitude != null) 'latitude': latitude,
        if (longitude != null) 'longitude': longitude,
      },
    ),
  );

  Future<void> delete(String id) => _dio.delete<dynamic>('/places/$id');

  Future<PlaceModel> addRoom(String placeId, String name, String kind) async =>
      _one(
        await _dio.post<dynamic>(
          '/places/$placeId/rooms',
          data: {'name': name, 'kind': kind},
        ),
      );

  Future<PlaceModel> updateRoom(
    String placeId,
    String roomId,
    String name,
    String kind,
  ) async => _one(
    await _dio.patch<dynamic>(
      '/places/$placeId/rooms/$roomId',
      data: {'name': name, 'kind': kind},
    ),
  );

  Future<void> deleteRoom(String placeId, String roomId) =>
      _dio.delete<dynamic>('/places/$placeId/rooms/$roomId');
}
