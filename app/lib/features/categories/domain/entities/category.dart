import 'package:equatable/equatable.dart';

class Category extends Equatable {
  const Category({
    required this.id,
    required this.name,
    required this.icon,
    required this.art,
    required this.isOther,
  });

  final String id;
  final String name;

  /// Nom d'une icône de l'app.
  final String icon;

  /// Clé de l'illustration (electricity, water, equipment, aircon, doors, internet, generic).
  final String art;

  /// « Autre » : la personne écrit elle-même la panne. Elle ne peut pas être modifiée ni supprimée.
  final bool isOther;

  @override
  List<Object?> get props => [id, name, icon, art, isOther];
}

/// Icônes proposées au responsable pour une nouvelle catégorie.
const kCategoryIcons = [
  'zap',
  'droplet',
  'monitor',
  'snow',
  'door',
  'wifi',
  'wrench',
  'alert',
  'building',
  'key',
  'home',
  'target',
];
