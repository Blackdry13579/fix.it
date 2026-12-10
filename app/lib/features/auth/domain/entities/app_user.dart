import 'package:equatable/equatable.dart';

enum UserRole {
  reporter('reporter', 'Demandeur'),
  technician('technician', 'Technicien'),
  manager('manager', 'Responsable'),
  admin('admin', 'Administrateur');

  const UserRole(this.api, this.label);

  /// Valeur échangée avec l'API.
  final String api;

  /// Texte affiché.
  final String label;

  static UserRole fromApi(String? v) => UserRole.values.firstWhere(
    (r) => r.api == v,
    orElse: () => UserRole.reporter,
  );
}

class AppUser extends Equatable {
  const AppUser({
    required this.id,
    required this.name,
    required this.email,
    required this.role,
    this.specialties = const [],
    this.since = '',
  });

  final String id;
  final String name;
  final String email;
  final UserRole role;
  final List<String> specialties;
  final String since;

  bool get isReporter => role == UserRole.reporter;
  bool get isTechnician => role == UserRole.technician;
  bool get isManager => role == UserRole.manager;
  bool get isAdmin => role == UserRole.admin;

  /// L’administrateur partage les actions de gestion du responsable.
  bool get canManageTickets => isManager || isAdmin;

  @override
  List<Object?> get props => [id, name, email, role, specialties, since];
}
