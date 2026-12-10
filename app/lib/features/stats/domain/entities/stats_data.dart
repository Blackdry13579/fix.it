import 'package:equatable/equatable.dart';

class StatsData extends Equatable {
  const StatsData({
    required this.days,
    required this.total,
    required this.resolutionRate,
    required this.averageResolutionHours,
    required this.byPlace,
    required this.byCategory,
    this.statusCounts,
    this.team = const [],
  });

  final int days;
  final int total;

  /// Pourcentage de pannes clôturées (0 à 100).
  final int resolutionRate;
  final double averageResolutionHours;
  final Map<String, int> byPlace;
  final Map<String, int> byCategory;
  final Map<String, int>? statusCounts;
  final List<StatsTeamMember> team;

  /// « 4,2 h » ou « 1,5 j » quand c'est long.
  String get averageLabel {
    if (averageResolutionHours >= 48) {
      return '${(averageResolutionHours / 24).toStringAsFixed(1).replaceAll('.', ',')} j';
    }
    return '${averageResolutionHours.toStringAsFixed(1).replaceAll('.', ',')} h';
  }

  @override
  List<Object?> get props => [
    days,
    total,
    resolutionRate,
    averageResolutionHours,
    byPlace,
    byCategory,
    statusCounts,
    team,
  ];
}

class StatsTeamMember extends Equatable {
  const StatsTeamMember({
    required this.id,
    required this.name,
    required this.active,
    required this.closed,
  });
  final String id, name;
  final int active, closed;
  @override
  List<Object?> get props => [id, name, active, closed];
}
