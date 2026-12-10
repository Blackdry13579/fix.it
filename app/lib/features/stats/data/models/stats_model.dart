import '../../domain/entities/stats_data.dart';

class StatsModel extends StatsData {
  const StatsModel({
    required super.days,
    required super.total,
    required super.resolutionRate,
    required super.averageResolutionHours,
    required super.byPlace,
    required super.byCategory,
    super.statusCounts,
    super.team,
  });

  static Map<String, int> _counts(Object? raw) => {
    for (final e in (raw as Map? ?? const {}).entries)
      '${e.key}': (e.value as num).toInt(),
  };

  factory StatsModel.fromJson(Map<String, dynamic> j) => StatsModel(
    days: (j['days'] as num).toInt(),
    total: (j['total'] as num).toInt(),
    resolutionRate: (j['resolutionRate'] as num).toInt(),
    averageResolutionHours: (j['averageResolutionHours'] as num).toDouble(),
    byPlace: _counts(j['byPlace']),
    byCategory: _counts(j['byCategory']),
    statusCounts: j['statusCounts'] == null ? null : _counts(j['statusCounts']),
    team: [
      for (final item in (j['team'] as List? ?? const []))
        StatsTeamMember(
          id: item['id'] as String,
          name: item['name'] as String,
          active: (item['active'] as num).toInt(),
          closed: (item['closed'] as num).toInt(),
        ),
    ],
  );
}
