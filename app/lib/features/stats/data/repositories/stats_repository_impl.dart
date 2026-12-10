import '../../../../core/network/error_mapper.dart';
import '../../../../core/result/result.dart';
import '../../domain/entities/stats_data.dart';
import '../../domain/repositories/stats_repository.dart';
import '../datasources/stats_remote_datasource.dart';

class StatsRepositoryImpl implements StatsRepository {
  const StatsRepositoryImpl(this._remote);
  final StatsRemoteDataSource _remote;

  @override
  Future<Result<StatsData>> loadPeriod({DateTime? start, DateTime? end}) =>
      guard<StatsData>(() => _remote.loadPeriod(start: start, end: end));

  @override
  Future<Result<StatsData>> load({required int days}) =>
      guard<StatsData>(() => _remote.load(days));
}
