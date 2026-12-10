import '../../../../core/result/result.dart';
import '../entities/place.dart';
import '../repositories/places_repository.dart';

class GetPlaces {
  const GetPlaces(this._repo);
  final PlacesRepository _repo;
  Future<Result<List<Place>>> call() => _repo.list();
}

class FindNearestPlace {
  const FindNearestPlace(this._repo);
  final PlacesRepository _repo;
  Future<Result<Place>> call({
    required double latitude,
    required double longitude,
  }) => _repo.nearest(latitude: latitude, longitude: longitude);
}

class CreatePlace {
  const CreatePlace(this._repo);
  final PlacesRepository _repo;
  Future<Result<Place>> call({
    required String name,
    required String kind,
    double? latitude,
    double? longitude,
  }) => latitude == null
      ? _repo.create(name: name, kind: kind)
      : _repo.create(
          name: name,
          kind: kind,
          latitude: latitude,
          longitude: longitude,
        );
}

class UpdatePlace {
  const UpdatePlace(this._repo);
  final PlacesRepository _repo;
  Future<Result<Place>> call({
    required String id,
    required String name,
    required String kind,
    double? latitude,
    double? longitude,
  }) => latitude == null
      ? _repo.update(id: id, name: name, kind: kind)
      : _repo.update(
          id: id,
          name: name,
          kind: kind,
          latitude: latitude,
          longitude: longitude,
        );
}

class DeletePlace {
  const DeletePlace(this._repo);
  final PlacesRepository _repo;
  Future<Result<void>> call(String id) => _repo.delete(id);
}

class AddRoom {
  const AddRoom(this._repo);
  final PlacesRepository _repo;
  Future<Result<Place>> call({
    required String placeId,
    required String name,
    required String kind,
  }) => _repo.addRoom(placeId: placeId, name: name, kind: kind);
}

class UpdateRoom {
  const UpdateRoom(this._repo);
  final PlacesRepository _repo;
  Future<Result<Place>> call({
    required String placeId,
    required String roomId,
    required String name,
    required String kind,
  }) => _repo.updateRoom(
    placeId: placeId,
    roomId: roomId,
    name: name,
    kind: kind,
  );
}

class DeleteRoom {
  const DeleteRoom(this._repo);
  final PlacesRepository _repo;
  Future<Result<void>> call({
    required String placeId,
    required String roomId,
  }) => _repo.deleteRoom(placeId: placeId, roomId: roomId);
}
