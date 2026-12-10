import '../../../../core/result/result.dart';
import '../entities/ticket.dart';

abstract interface class TicketsRepository {
  /// Les pannes que la personne a le droit de voir (le serveur filtre selon le rôle).
  Future<Result<List<Ticket>>> list();

  /// Dernière liste enregistrée sur le téléphone (jamais un appel réseau).
  void startCacheSession(String userId);
  List<Ticket> cached(String userId);
  Future<void> cache(String userId, List<Ticket> tickets);
  Future<void> clearCache();

  Future<Result<Ticket>> get(String id);
  Future<Result<Ticket>> create(ReportDraft draft);

  /// Pannes publiques ouvertes de la même catégorie et du même lieu (anti-doublon).
  Future<Result<List<Ticket>>> duplicates({
    required String categoryId,
    required String placeId,
  });
  Future<Result<Ticket>> plusOne(String id);
  Future<Result<Ticket>> assign(String id, String technicianId);
  Future<Result<Ticket>> start(String id);
  Future<Result<Ticket>> close(String id, String note);
  Future<Result<Ticket>> block(
    String id, {
    required String reason,
    required String note,
  });
  Future<Result<Ticket>> unblock(String id);
  Future<Result<Ticket>> comment(String id, String text);
  Future<Result<Ticket>> blockMessage(String id, String text);
}
