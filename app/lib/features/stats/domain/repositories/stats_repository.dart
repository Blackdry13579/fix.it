import '../../../../core/result/result.dart';
import '../entities/stats_data.dart';

abstract interface class StatsRepository {
  Future<Result<StatsData>> load({required int days});
  Future<Result<StatsData>> loadPeriod({DateTime? start, DateTime? end});
}
