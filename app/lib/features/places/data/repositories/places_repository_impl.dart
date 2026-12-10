import '../../../../core/network/error_mapper.dart';
import '../../../../core/result/result.dart';
import '../../domain/entities/place.dart';
import '../../domain/repositories/places_repository.dart';
import '../datasources/places_remote_datasource.dart';

class PlacesRepositoryImpl implements PlacesRepository {
  const PlacesRepositoryImpl(this._remote);
  final PlacesRemoteDataSource _remote;

  @override
  Future<Result<List<Place>>> list() =>
      guard<List<Place>>(() => _remote.list());

  @override
  Future<Result<Place>> nearest({
    required double latitude,
    required double longitude,
  }) => guard<Place>(() => _remote.nearest(latitude, longitude));

  @override
  Future<Result<Place>> create({
    required String name,
    required String kind,
    double? latitude,
    double? longitude,
  }) => guard<Place>(
    () => _remote.create(name, kind, latitude: latitude, longitude: longitude),
  );

  @override
  Future<Result<Place>> update({
    required String id,
    required String name,
    required String kind,
    double? latitude,
    double? longitude,
  }) => guard<Place>(
    () => _remote.update(
      id,
      name,
      kind,
      latitude: latitude,
      longitude: longitude,
    ),
  );

  @override
  Future<Result<void>> delete(String id) =>
      guard<void>(() => _remote.delete(id));

  @override
  Future<Result<Place>> addRoom({
    required String placeId,
    required String name,
    required String kind,
  }) => guard<Place>(() => _remote.addRoom(placeId, name, kind));

  @override
  Future<Result<Place>> updateRoom({
    required String placeId,
    required String roomId,
    required String name,
    required String kind,
  }) => guard<Place>(() => _remote.updateRoom(placeId, roomId, name, kind));

  @override
  Future<Result<void>> deleteRoom({
    required String placeId,
    required String roomId,
  }) => guard<void>(() => _remote.deleteRoom(placeId, roomId));
}
