import '../../../../core/result/result.dart';
import '../entities/stats_data.dart';
import '../repositories/stats_repository.dart';

class GetStats {
  const GetStats(this._repo);
  final StatsRepository _repo;
  Future<Result<StatsData>> call({required int days}) => _repo.load(days: days);
  Future<Result<StatsData>> period({DateTime? start, DateTime? end}) =>
      _repo.loadPeriod(start: start, end: end);
}
