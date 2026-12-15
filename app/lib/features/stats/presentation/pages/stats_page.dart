import '../../../../core/shell/management_frame.dart';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import '../../../profile/presentation/cubit/settings_cubit.dart';

import '../../../../core/responsive/responsive.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text.dart';
import '../../../../core/widgets/fx_layout.dart';
import '../../../../core/widgets/fx_states.dart';
import '../../../tickets/presentation/widgets/manager_list_controls.dart';
import '../../../notifications/presentation/bloc/notifications_bloc.dart'
    show LoadStatus;
import '../bloc/stats_bloc.dart';
import '../../domain/entities/stats_data.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

const _palette = [
  Color(0xFF0B0B0C),
  Color(0xFFFFC400),
  Color(0xFF6B6B66),
  Color(0xFFB38900),
  Color(0xFFA8A8A0),
  Color(0xFF3A3A36),
];

/// Statistiques : taux de résolution, délai moyen, pannes par bâtiment et par catégorie.
class StatsPage extends StatefulWidget {
  const StatsPage({super.key});

  @override
  State<StatsPage> createState() => _StatsPageState();
}

enum _Period { today, week, month, year, all, custom }

class _StatsPageState extends State<StatsPage> {
  int _tab = 0;
  _Period _period = _Period.month;
  DateTimeRange? _custom;

  void _apply(_Period period, [DateTimeRange? selected]) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final DateTime start;
    final DateTime end;
    switch (period) {
      case _Period.all:
        context.read<StatsBloc>().add(const StatsRequested.all());
        return;
      case _Period.today:
        start = today;
        end = DateTime(today.year, today.month, today.day + 1);
      case _Period.week:
        start = DateTime(
          today.year,
          today.month,
          today.day - (today.weekday - 1),
        );
        end = DateTime(start.year, start.month, start.day + 7);
      case _Period.month:
        start = DateTime(today.year, today.month);
        end = DateTime(today.year, today.month + 1);
      case _Period.year:
        start = DateTime(today.year);
        end = DateTime(today.year + 1);
      case _Period.custom:
        final range = selected!;
        start = DateTime(range.start.year, range.start.month, range.start.day);
        end = DateTime(range.end.year, range.end.month, range.end.day + 1);
    }
    context.read<StatsBloc>().add(StatsRequested.range(start, end));
  }

  Future<void> _select(_Period period) async {
    DateTimeRange? selected;
    if (period == _Period.custom) {
      final now = DateTime.now();
      final language = context.read<SettingsCubit>().state.language;
      selected = await showDateRangePicker(
        context: context,
        builder: (context, child) => Localizations.override(
          context: context,
          locale: Locale(language),
          delegates: GlobalMaterialLocalizations.delegates,
          child: child,
        ),
        firstDate: DateTime(2000),
        lastDate: now,
        initialDateRange: _custom,
      );
      if (selected == null || !mounted) return;
    }
    setState(() {
      _period = period;
      if (selected != null) _custom = selected;
    });
    _apply(period, selected);
  }

  String _date(DateTime date) =>
      '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';
  String get _periodLabel => switch (_period) {
    _Period.today => 'Aujourd’hui',
    _Period.week => 'Cette semaine',
    _Period.month => 'Ce mois',
    _Period.year => 'Cette année',
    _Period.all => 'Toutes les dates',
    _Period.custom => '${_date(_custom!.start)} – ${_date(_custom!.end)}',
  };
  @override
  void initState() {
    super.initState();
    final bloc = context.read<StatsBloc>();
    if (bloc.state.status == LoadStatus.initial) {
      _apply(_Period.month);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = context.watch<SettingsCubit>().state.t;
    return Scaffold(
      body: SafeArea(
        child: BlocBuilder<StatsBloc, StatsState>(
          builder: (context, s) {
            final d = s.data;
            return PageColumn(
              max: context.isDesktop ? 1100 : 1200,
              children: [
                const ManagementTopBar(
                  title: 'Statistiques',
                  compactBack: true,
                ),
                const SizedBox(height: 16),
                ManagerTabs(
                  radius: 14,
                  labels: context.isDesktop
                      ? const ['Synthèse', 'Équipe']
                      : const ['Vue globale', 'Bâtiments', 'Pannes', 'Équipe'],
                  index: context.isDesktop ? (_tab == 3 ? 1 : 0) : _tab,
                  onChanged: context.isDesktop
                      ? (value) => setState(() => _tab = value == 1 ? 3 : 0)
                      : (value) => setState(() => _tab = value),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        t('Période'),
                        style: AppText.body(12, weight: FontWeight.w600),
                      ),
                    ),
                    PopupMenuButton<_Period>(
                      tooltip: t('Choisir la période'),
                      onSelected: _select,
                      itemBuilder: (context) => [
                        for (final option in const [
                          (_Period.today, 'Aujourd’hui'),
                          (_Period.week, 'Cette semaine'),
                          (_Period.month, 'Ce mois'),
                          (_Period.year, 'Cette année'),
                          (_Period.all, 'Toutes les dates'),
                          (_Period.custom, 'Période personnalisée'),
                        ])
                          PopupMenuItem(
                            value: option.$1,
                            child: Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    t(option.$2),
                                    style: AppText.body(12),
                                  ),
                                ),
                                if (_period == option.$1)
                                  const Icon(LucideIcons.check, size: 17),
                              ],
                            ),
                          ),
                      ],
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 9,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          border: Border.all(color: AppColors.line),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(LucideIcons.calendarDays, size: 17),
                            const SizedBox(width: 7),
                            Text(
                              t(_periodLabel),
                              style: AppText.body(11, weight: FontWeight.w600),
                            ),
                            const SizedBox(width: 5),
                            const Icon(LucideIcons.chevronDown, size: 16),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                if (s.status == LoadStatus.failure)
                  ErrorState(
                    onRetry: () => _apply(_period, _custom),
                    text:
                        'Impossible de charger les statistiques. Vérifiez internet puis réessayez.',
                  )
                else if (s.status == LoadStatus.loading || d == null)
                  const SkeletonCard()
                else ...[
                  if (context.isDesktop && _tab != 3) ...[
                    _StatsKpiRow(data: d),
                    const SizedBox(height: 12),
                    Row(
                      key: const ValueKey('stats-charts-row'),
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(child: _ByPlace(data: d.byPlace)),
                        const SizedBox(width: 12),
                        Expanded(child: _ByCategory(data: d.byCategory)),
                      ],
                    ),
                    const SizedBox(height: 12),
                    _Overview(
                      statusCounts: d.statusCounts,
                      total: d.total,
                      resolutionRate: d.resolutionRate,
                      average: d.averageLabel,
                    ),
                  ] else if (_tab == 3)
                    _TeamStats(team: d.team)
                  else ...[
                    if (_tab == 0)
                      _Overview(
                        statusCounts: d.statusCounts,
                        total: d.total,
                        resolutionRate: d.resolutionRate,
                        average: d.averageLabel,
                      ),
                    if (_tab == 0 && context.isWide) ...[
                      const SizedBox(height: 12),
                      Row(
                        key: const ValueKey('stats-charts-row'),
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(child: _ByPlace(data: d.byPlace)),
                          const SizedBox(width: 12),
                          Expanded(child: _ByCategory(data: d.byCategory)),
                        ],
                      ),
                    ] else ...[
                      if (_tab == 0 || _tab == 1) ...[
                        const SizedBox(height: 12),
                        _ByPlace(data: d.byPlace),
                      ],
                      if (_tab == 0 || _tab == 2) ...[
                        const SizedBox(height: 12),
                        _ByCategory(data: d.byCategory),
                      ],
                    ],
                  ],
                ],
              ],
            );
          },
        ),
      ),
    );
  }
}

/// Rangée de 4 KPI des statistiques sur ordinateur.
class _StatsKpiRow extends StatelessWidget {
  const _StatsKpiRow({required this.data});
  final StatsData data;

  @override
  Widget build(BuildContext context) {
    final counts = data.statusCounts;
    return Row(
      key: const ValueKey('stats-kpi-row'),
      children: [
        Expanded(
          child: Kpi(
            title: 'Signalements',
            icon: 'list',
            caption: 'sur la période',
            count: data.total,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Kpi(
            title: 'À affecter',
            icon: 'clock',
            caption: 'en attente',
            count: counts?['fresh'] ?? 0,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Kpi(
            title: 'En cours',
            icon: 'wrench',
            caption: 'interventions',
            count: counts?['active'] ?? 0,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Kpi(
            title: 'Clôturés',
            icon: 'check',
            caption: 'taux ${data.resolutionRate} %',
            count: counts?['closed'] ?? 0,
          ),
        ),
      ],
    );
  }
}

class _TeamStats extends StatelessWidget {
  const _TeamStats({required this.team});
  final List<StatsTeamMember> team;
  @override
  Widget build(BuildContext context) {
    if (team.isEmpty) {
      return const EmptyState(
        title: 'Aucune intervention',
        text: 'Aucune intervention affectée sur cette période.',
        icon: 'users',
      );
    }
    return FxPanel(
      radius: 12,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Interventions par technicien',
            style: AppText.body(14, weight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          for (final technician in team)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      technician.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.body(12, weight: FontWeight.w600),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    '${technician.active} active(s) · ${technician.closed} terminée(s)',
                    style: AppText.body(10.5, color: AppColors.mute),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _Overview extends StatelessWidget {
  const _Overview({
    required this.statusCounts,
    required this.total,
    required this.resolutionRate,
    required this.average,
  });
  final int total, resolutionRate;
  final Map<String, int>? statusCounts;
  final String average;
  @override
  Widget build(BuildContext context) {
    final reliableBreakdown = statusCounts != null;
    final fresh = statusCounts?['fresh'] ?? 0;
    final active = statusCounts?['active'] ?? 0;
    final closed = statusCounts?['closed'] ?? 0;
    final blocked = statusCounts?['blocked'] ?? 0;
    return FxPanel(
      radius: 12,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Vue d’ensemble',
            style: AppText.body(15, weight: FontWeight.w700),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Text('$total', style: AppText.display(24)),
              const SizedBox(width: 6),
              Text(
                'signalements',
                style: AppText.body(12, color: AppColors.mute),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (reliableBreakdown) ...[
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: SizedBox(
                height: 9,
                child: Row(
                  children: [
                    if (fresh > 0)
                      Expanded(
                        flex: fresh,
                        child: Container(color: AppColors.brand),
                      ),
                    if (active > 0)
                      Expanded(
                        flex: active,
                        child: Container(color: const Color(0xffaaaaaa)),
                      ),
                    if (closed > 0)
                      Expanded(
                        flex: closed,
                        child: Container(color: const Color(0xff171717)),
                      ),
                    if (fresh + active + closed == 0)
                      Expanded(child: Container(color: AppColors.line)),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            for (final row in [
              ('À affecter', fresh),
              ('En cours', active),
              ('Clôturés', closed),
              ('Blocages', blocked),
            ])
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        row.$1,
                        style: AppText.body(12, color: AppColors.ink2),
                      ),
                    ),
                    Text(
                      '${row.$2}',
                      style: AppText.body(12, weight: FontWeight.w700),
                    ),
                  ],
                ),
              ),
          ] else
            Text(
              'Répartition indisponible. Actualisez les signalements.',
              style: AppText.body(11, color: AppColors.mute),
            ),
          const Divider(height: 24),
          Row(
            children: [
              Expanded(
                child: Text('Taux de résolution', style: AppText.body(12)),
              ),
              Text(
                '$resolutionRate %',
                style: AppText.body(13, weight: FontWeight.w700),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(child: Text('Temps moyen', style: AppText.body(12))),
              Text(average, style: AppText.body(13, weight: FontWeight.w700)),
            ],
          ),
        ],
      ),
    );
  }
}

class _ByPlace extends StatelessWidget {
  const _ByPlace({required this.data});

  final Map<String, int> data;

  @override
  Widget build(BuildContext context) {
    final total = data.values.fold<int>(0, (a, b) => a + b);
    final mx = data.values.fold<int>(1, math.max);
    return FxPanel(
      radius: 12,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Pannes par bâtiment',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.display(15, weight: FontWeight.w800),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                '$total au total',
                style: AppText.body(12.5, color: AppColors.mute),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (data.isEmpty)
            Text(
              'Aucune panne sur cette période.',
              style: AppText.body(13.5, color: AppColors.mute),
            ),
          for (final e in data.entries)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 5),
              child: LayoutBuilder(
                builder: (context, c) {
                  final name = Text(
                    e.key,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.body(13, weight: FontWeight.w600),
                  );
                  final value = SizedBox(
                    width: 34,
                    child: Text(
                      '${e.value}',
                      textAlign: TextAlign.right,
                      style: AppText.body(13, weight: FontWeight.w800),
                    ),
                  );
                  final bar = TweenAnimationBuilder<double>(
                    tween: Tween(begin: 0, end: e.value / mx),
                    duration: const Duration(milliseconds: 700),
                    curve: Curves.easeOutCubic,
                    builder: (_, v, __) => ClipRRect(
                      borderRadius: BorderRadius.circular(6),
                      child: LinearProgressIndicator(
                        value: v,
                        minHeight: 12,
                        backgroundColor: AppColors.trackGrey,
                        color: AppColors.ink,
                      ),
                    ),
                  );
                  if (c.maxWidth < 420) {
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(child: name),
                            const SizedBox(width: 8),
                            value,
                          ],
                        ),
                        const SizedBox(height: 6),
                        SizedBox(width: double.infinity, child: bar),
                      ],
                    );
                  }
                  return Row(
                    children: [
                      SizedBox(width: 96, child: name),
                      Expanded(child: bar),
                      value,
                    ],
                  );
                },
              ),
            ),
        ],
      ),
    );
  }
}

class _ByCategory extends StatelessWidget {
  const _ByCategory({required this.data});

  final Map<String, int> data;

  @override
  Widget build(BuildContext context) {
    final entries = data.entries.toList();
    final total = entries.fold<int>(0, (a, b) => a + b.value);
    return FxPanel(
      radius: 12,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Par catégorie',
            style: AppText.display(15, weight: FontWeight.w800),
          ),
          const SizedBox(height: 12),
          if (total == 0)
            Text(
              'Aucune panne sur cette période.',
              style: AppText.body(13.5, color: AppColors.mute),
            )
          else
            Wrap(
              spacing: 24,
              runSpacing: 16,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                SizedBox(
                  width: 130,
                  height: 130,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      TweenAnimationBuilder<double>(
                        tween: Tween(begin: 0, end: 1),
                        duration: const Duration(milliseconds: 800),
                        curve: Curves.easeOutCubic,
                        builder: (_, v, __) => CustomPaint(
                          size: const Size(130, 130),
                          painter: _DonutPainter(
                            values: [
                              for (final e in entries) e.value.toDouble(),
                            ],
                            progress: v,
                          ),
                        ),
                      ),
                      Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            '$total',
                            style: AppText.display(24, weight: FontWeight.w800),
                          ),
                          Text(
                            'pannes',
                            style: AppText.body(11.5, color: AppColors.mute),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                ConstrainedBox(
                  constraints: const BoxConstraints(
                    minWidth: 200,
                    maxWidth: 360,
                  ),
                  child: Column(
                    children: [
                      for (final (i, e) in entries.indexed)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 4),
                          child: Row(
                            children: [
                              Container(
                                width: 12,
                                height: 12,
                                decoration: BoxDecoration(
                                  color: _palette[i % _palette.length],
                                  borderRadius: BorderRadius.circular(4),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  e.key,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: AppText.body(13),
                                ),
                              ),
                              Text(
                                '${e.value}',
                                style: AppText.body(
                                  13,
                                  weight: FontWeight.w800,
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }
}

class _DonutPainter extends CustomPainter {
  _DonutPainter({required this.values, required this.progress});

  final List<double> values;
  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    const stroke = 22.0;
    final rect = Rect.fromLTWH(
      stroke / 2,
      stroke / 2,
      size.width - stroke,
      size.height - stroke,
    );
    final total = values.fold<double>(0, (a, b) => a + b);
    if (total == 0) return;
    var start = -math.pi / 2;
    for (final (i, v) in values.indexed) {
      final sweep = v / total * 2 * math.pi * progress;
      canvas.drawArc(
        rect,
        start,
        math.max(0, sweep - 0.02),
        false,
        Paint()
          ..color = _palette[i % _palette.length]
          ..style = PaintingStyle.stroke
          ..strokeWidth = stroke,
      );
      start += sweep;
    }
  }

  @override
  bool shouldRepaint(covariant _DonutPainter old) =>
      old.progress != progress || old.values != values;
}
