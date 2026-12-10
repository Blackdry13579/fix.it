import 'package:equatable/equatable.dart';

class Room extends Equatable {
  const Room({required this.id, required this.name, required this.kind});

  final String id;
  final String name;
  final String kind;

  @override
  List<Object?> get props => [id, name, kind];
}

class Place extends Equatable {
  const Place({
    required this.id,
    required this.name,
    required this.kind,
    required this.rooms,
    this.latitude,
    this.longitude,
  });

  final String id;
  final String name;
  final String kind;
  final List<Room> rooms;
  final double? latitude;
  final double? longitude;

  @override
  List<Object?> get props => [id, name, kind, rooms, latitude, longitude];
}

const kPlaceKinds = [
  'Bâtiment',
  'Résidence',
  'Restaurant',
  'Bibliothèque',
  'Extérieur',
];
const kRoomKinds = [
  'Salle de cours',
  'Laboratoire',
  'Bureau',
  'Toilettes',
  'Couloir',
  'Autre',
];
