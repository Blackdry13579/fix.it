import '../../../../core/result/result.dart';
import '../entities/ticket.dart';
import '../repositories/tickets_repository.dart';

class GetTickets {
  const GetTickets(this._repo);
  final TicketsRepository _repo;
  Future<Result<List<Ticket>>> call() => _repo.list();
}

/// F9 : la liste du téléphone s'affiche avant même la première réponse réseau.
class StartTicketsCacheSession {
  const StartTicketsCacheSession(this._repo);
  final TicketsRepository _repo;
  void call(String userId) => _repo.startCacheSession(userId);
}

class GetCachedTickets {
  const GetCachedTickets(this._repo);
  final TicketsRepository _repo;
  List<Ticket> call(String userId) => _repo.cached(userId);
}

class CacheTickets {
  const CacheTickets(this._repo);
  final TicketsRepository _repo;
  Future<void> call(String userId, List<Ticket> tickets) =>
      _repo.cache(userId, tickets);
}

class ClearTicketsCache {
  const ClearTicketsCache(this._repo);
  final TicketsRepository _repo;
  Future<void> call() => _repo.clearCache();
}

class GetTicket {
  const GetTicket(this._repo);
  final TicketsRepository _repo;
  Future<Result<Ticket>> call(String id) => _repo.get(id);
}

class CreateTicket {
  const CreateTicket(this._repo);
  final TicketsRepository _repo;
  Future<Result<Ticket>> call(ReportDraft draft) => _repo.create(draft);
}

class FindDuplicates {
  const FindDuplicates(this._repo);
  final TicketsRepository _repo;
  Future<Result<List<Ticket>>> call({
    required String categoryId,
    required String placeId,
  }) => _repo.duplicates(categoryId: categoryId, placeId: placeId);
}

class AddPlusOne {
  const AddPlusOne(this._repo);
  final TicketsRepository _repo;
  Future<Result<Ticket>> call(String id) => _repo.plusOne(id);
}

class AssignTicket {
  const AssignTicket(this._repo);
  final TicketsRepository _repo;
  Future<Result<Ticket>> call(String id, String technicianId) =>
      _repo.assign(id, technicianId);
}

class StartTicket {
  const StartTicket(this._repo);
  final TicketsRepository _repo;
  Future<Result<Ticket>> call(String id) => _repo.start(id);
}

class CloseTicket {
  const CloseTicket(this._repo);
  final TicketsRepository _repo;
  Future<Result<Ticket>> call(String id, String note) => _repo.close(id, note);
}

class BlockTicket {
  const BlockTicket(this._repo);
  final TicketsRepository _repo;
  Future<Result<Ticket>> call(
    String id, {
    required String reason,
    required String note,
  }) => _repo.block(id, reason: reason, note: note);
}

class UnblockTicket {
  const UnblockTicket(this._repo);
  final TicketsRepository _repo;
  Future<Result<Ticket>> call(String id) => _repo.unblock(id);
}

class AddComment {
  const AddComment(this._repo);
  final TicketsRepository _repo;
  Future<Result<Ticket>> call(String id, String text) =>
      _repo.comment(id, text);
}

class AddBlockMessage {
  const AddBlockMessage(this._repo);
  final TicketsRepository _repo;
  Future<Result<Ticket>> call(String id, String text) =>
      _repo.blockMessage(id, text);
}
