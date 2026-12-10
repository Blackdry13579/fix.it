import '../../../../core/result/result.dart';
import '../entities/place.dart';

abstract interface class PlacesRepository {
  Future<Result<List<Place>>> list();

  /// Le lieu le plus proche d'une position GPS (le serveur compare les coordonnées).
  Future<Result<Place>> nearest({
    required double latitude,
    required double longitude,
  });
  Future<Result<Place>> create({
    required String name,
    required String kind,
    double? latitude,
    double? longitude,
  });
  Future<Result<Place>> update({
    required String id,
    required String name,
    required String kind,
    double? latitude,
    double? longitude,
  });
  Future<Result<void>> delete(String id);
  Future<Result<Place>> addRoom({
    required String placeId,
    required String name,
    required String kind,
  });
  Future<Result<Place>> updateRoom({
    required String placeId,
    required String roomId,
    required String name,
    required String kind,
  });
  Future<Result<void>> deleteRoom({
    required String placeId,
    required String roomId,
  });
}
