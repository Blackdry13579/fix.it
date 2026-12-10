import '../../domain/entities/place.dart';

class PlaceModel extends Place {
  const PlaceModel({
    required super.id,
    required super.name,
    required super.kind,
    required super.rooms,
    super.latitude,
    super.longitude,
  });

  factory PlaceModel.fromJson(Map<String, dynamic> j) => PlaceModel(
    id: j['id'] as String,
    name: j['name'] as String,
    kind: (j['kind'] as String?) ?? 'Bâtiment',
    latitude: (j['latitude'] as num?)?.toDouble(),
    longitude: (j['longitude'] as num?)?.toDouble(),
    rooms: [
      for (final r in (j['rooms'] as List? ?? const []))
        Room(
          id: (r as Map)['id'] as String,
          name: r['name'] as String,
          kind: (r['kind'] as String?) ?? 'Autre',
        ),
    ],
  );
}
