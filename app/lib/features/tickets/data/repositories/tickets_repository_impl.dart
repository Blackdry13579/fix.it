import '../../../../core/network/error_mapper.dart';
import '../../../../core/result/result.dart';
import '../../domain/entities/ticket.dart';
import '../../domain/repositories/tickets_repository.dart';
import '../datasources/tickets_local_datasource.dart';
import '../datasources/tickets_remote_datasource.dart';

class TicketsRepositoryImpl implements TicketsRepository {
  const TicketsRepositoryImpl(this._remote, this._local);
  final TicketsRemoteDataSource _remote;
  final TicketsLocalDataSource _local;

  @override
  Future<Result<List<Ticket>>> list() =>
      guard<List<Ticket>>(() => _remote.list());

  @override
  void startCacheSession(String userId) => _local.startSession(userId);

  @override
  List<Ticket> cached(String userId) => _local.read(userId);

  @override
  Future<void> cache(String userId, List<Ticket> tickets) =>
      _local.write(userId, tickets);

  @override
  Future<void> clearCache() => _local.clear();

  @override
  Future<Result<Ticket>> get(String id) => guard<Ticket>(() => _remote.get(id));

  @override
  Future<Result<Ticket>> create(ReportDraft draft) =>
      guard<Ticket>(() => _remote.create(draft));

  @override
  Future<Result<List<Ticket>>> duplicates({
    required String categoryId,
    required String placeId,
  }) => guard<List<Ticket>>(() => _remote.duplicates(categoryId, placeId));

  @override
  Future<Result<Ticket>> plusOne(String id) =>
      guard<Ticket>(() => _remote.plusOne(id));

  @override
  Future<Result<Ticket>> assign(String id, String technicianId) =>
      guard<Ticket>(() => _remote.assign(id, technicianId));

  @override
  Future<Result<Ticket>> start(String id) =>
      guard<Ticket>(() => _remote.start(id));

  @override
  Future<Result<Ticket>> close(String id, String note) =>
      guard<Ticket>(() => _remote.close(id, note));

  @override
  Future<Result<Ticket>> block(
    String id, {
    required String reason,
    required String note,
  }) => guard<Ticket>(() => _remote.block(id, reason, note));

  @override
  Future<Result<Ticket>> unblock(String id) =>
      guard<Ticket>(() => _remote.unblock(id));

  @override
  Future<Result<Ticket>> comment(String id, String text) =>
      guard<Ticket>(() => _remote.comment(id, text));

  @override
  Future<Result<Ticket>> blockMessage(String id, String text) =>
      guard<Ticket>(() => _remote.blockMessage(id, text));
}
