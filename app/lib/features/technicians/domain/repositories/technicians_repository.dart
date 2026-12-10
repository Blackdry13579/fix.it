import '../../../../core/result/result.dart';
import '../entities/technician.dart';

abstract interface class TechniciansRepository {
  Future<Result<List<Technician>>> list();

  /// Tous les comptes sauf les responsables (page « Gestion des rôles »).
  Future<Result<List<Technician>>> people();
  Future<Result<TechnicianDetail>> detail(String id);

  /// Crée un technicien avec un mot de passe provisoire. Renvoie la fiche créée.
  Future<Result<Technician>> create({
    required String name,
    required String email,
    required List<String> specialties,
  });

  /// Passe un demandeur en technicien, ou l'inverse. role = "technician" ou "reporter".
  Future<Result<Technician>> setRole({
    required String userId,
    required String role,
  });
}
