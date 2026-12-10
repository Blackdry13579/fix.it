import 'package:equatable/equatable.dart';

import '../../../tickets/domain/entities/ticket.dart';

class Technician extends Equatable {
  const Technician({
    required this.id,
    required this.name,
    required this.email,
    required this.specialties,
    required this.since,
    required this.activeCount,
    required this.maxActive,
    required this.isAvailable,
    required this.closedCount,
    required this.isTechnician,
    this.temporaryPassword,
  });

  final String id;
  final String name;
  final String email;
  final List<String> specialties;
  final String since;
  final int activeCount;
  final int maxActive;
  final bool isAvailable;
  final int closedCount;

  /// false = simple demandeur (liste de la page « Gestion des rôles »).
  final bool isTechnician;

  /// Présent seulement dans la réponse de création, jamais dans les listes.
  final String? temporaryPassword;

  String get specialtiesText => specialties.join(' · ');

  @override
  List<Object?> get props => [
    id,
    name,
    email,
    specialties,
    since,
    activeCount,
    maxActive,
    isAvailable,
    closedCount,
    isTechnician,
    temporaryPassword,
  ];
}

class TechnicianDetail extends Equatable {
  const TechnicianDetail({
    required this.technician,
    required this.current,
    required this.done,
  });

  final Technician technician;
  final List<Ticket> current;
  final List<Ticket> done;

  @override
  List<Object?> get props => [technician, current, done];
}

/// Spécialités proposées à la création d'un technicien.
const kSpecialties = [
  'Électricité',
  'Eau et plomberie',
  'Matériel',
  'Climatisation',
  'Portes',
  'Internet',
];
