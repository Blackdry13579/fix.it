import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/responsive/responsive.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text.dart';
import '../../../../core/widgets/fx_layout.dart';
import '../../../../core/widgets/fx_states.dart';
import '../../../auth/presentation/bloc/auth_bloc.dart';
import '../../../notifications/presentation/bloc/notifications_bloc.dart'
    show LoadStatus;
import '../../../notifications/presentation/widgets/notification_bell.dart';
import '../../../technicians/domain/entities/technician.dart';
import '../../../technicians/presentation/bloc/technicians_bloc.dart';
import '../../../profile/presentation/cubit/settings_cubit.dart';
import '../../domain/entities/ticket.dart';
import '../bloc/tickets_bloc.dart';
import '../widgets/manager_menu_button.dart';

/// Dashboard partagé par le responsable et l’administrateur.
class ManagerHomePage extends StatefulWidget {
  const ManagerHomePage({super.key});
  @override
  State<ManagerHomePage> createState() => _ManagerHomePageState();
}

class _ManagerHomePageState extends State<ManagerHomePage> {
  String _query = '';

  void _openNew() => context.go('/my-reports?status=new');

  @override
  Widget build(BuildContext context) {
    final t = context.watch<SettingsCubit>().state.t;
    final auth = context.watch<AuthBloc>().state;
    final admin = auth is AuthLoggedIn && auth.user.isAdmin;
    final techniciansState = context.watch<TechniciansBloc>().state;
    final technicians = techniciansState.technicians;
    return SafeArea(
      bottom: false,
      child: BlocBuilder<TicketsBloc, TicketsState>(
        builder: (context, state) {
          final data = state.items;
          final searching = _query.trim().isNotEmpty;
          final fresh = data
              .where((ticket) => ticket.status == TicketStatus.fresh)
              .length;
          final active = data
              .where(
                (ticket) =>
                    ticket.status == TicketStatus.assigned ||
                    ticket.status == TicketStatus.inProgress,
              )
              .length;
          final closed = data
              .where((ticket) => ticket.status == TicketStatus.closed)
              .length;
          final blocked = newestFirst(
            data.where((ticket) => ticket.isBlocked && !ticket.isClosed),
          );
          final tickets = newestFirst(
            filterTickets(
              searching
                  ? data
                  : data.where((ticket) => ticket.status == TicketStatus.fresh),
              query: _query,
            ),
          );
          final matchingTechs = searching
              ? technicians
                    .where(
                      (tech) =>
                          '${tech.name} ${tech.email} ${tech.specialtiesText}'
                              .toLowerCase()
                              .contains(_query.trim().toLowerCase()),
                    )
                    .toList()
              : <Technician>[];
          final loading =
              state.status == LoadStatus.loading ||
              state.status == LoadStatus.initial;
          final failed = state.status == LoadStatus.failure;
          final sidePadding = context.isPhone
              ? 16.0
              : pageGutter(context, max: 1200);
          final overview = loading && data.isEmpty
              ? const SkeletonBox(height: 146, radius: 14)
              : failed && data.isEmpty
              ? ErrorState(
                  onRetry: () =>
                      context.read<TicketsBloc>().add(const TicketsRequested()),
                )
              : _DashboardOverview(
                  fresh: fresh,
                  active: active,
                  closed: closed,
                  blocked: blocked.length,
                  stale: state.fromCache,
                );
          final actions = Row(
            children: [
              Expanded(
                child: _DashboardAction(
                  label: t('Affecter panne'),
                  icon: LucideIcons.clipboardList,
                  onTap: !loading && !failed && fresh > 0 ? _openNew : null,
                  yellow: true,
                ),
              ),
              const SizedBox(width: 9),
              Expanded(
                child: _DashboardAction(
                  label: admin ? t('Utilisateurs') : t('Technicien'),
                  icon: LucideIcons.usersRound,
                  onTap: () =>
                      context.push(admin ? '/admin/users' : '/technicians'),
                ),
              ),
            ],
          );
          final blockedSection = Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _SectionLine(title: t('Blocages à traiter')),
              const SizedBox(height: 10),
              for (final ticket in blocked.take(3)) _BlockedRow(ticket),
              if (blocked.length > 3)
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton(
                    onPressed: () => context.go('/manager-interventions'),
                    child: Text(t('Voir toutes les interventions')),
                  ),
                ),
            ],
          );
          final Widget ticketsSection;
          if (loading && data.isEmpty) {
            ticketsSection = const Column(
              children: [
                SkeletonBox(height: 78, radius: 12),
                SizedBox(height: 8),
                SkeletonBox(height: 78, radius: 12),
              ],
            );
          } else if (!failed || data.isNotEmpty) {
            ticketsSection = tickets.isEmpty
                ? Padding(
                    padding: const EdgeInsets.symmetric(vertical: 18),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(
                          LucideIcons.circleCheck,
                          color: Color(0xff777777),
                          size: 19,
                        ),
                        const SizedBox(width: 8),
                        Flexible(
                          child: Text(
                            searching
                                ? t('Aucun signalement trouvé')
                                : t('Aucun nouveau signalement'),
                            style: AppText.body(12, color: AppColors.mute),
                          ),
                        ),
                      ],
                    ),
                  )
                : Column(
                    children: [
                      for (final ticket in tickets.take(searching ? 30 : 6))
                        _DashboardTicket(ticket),
                    ],
                  );
          } else {
            ticketsSection = const SizedBox.shrink();
          }
          final newHeader = _SectionLine(
            title: searching ? t('Signalements') : t('Nouveaux signalements'),
            action: searching ? null : t('Voir tout'),
            onTap: searching ? null : _openNew,
          );
          final kpiRow = Row(
            key: const ValueKey('manager-kpi-row'),
            children: [
              Expanded(
                child: Kpi(
                  title: t('À affecter'),
                  icon: 'list',
                  caption: t('en attente'),
                  count: fresh,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Kpi(
                  title: t('En cours'),
                  icon: 'wrench',
                  caption: t('interventions'),
                  count: active,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Kpi(
                  title: t('Clôturés'),
                  icon: 'check',
                  caption: t('résolus'),
                  count: closed,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Kpi(
                  title: t('Blocages'),
                  icon: 'alert',
                  caption: t('à traiter'),
                  count: blocked.length,
                ),
              ),
            ],
          );
          final desktopGrid = Row(
            key: const ValueKey('manager-dashboard-grid'),
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                flex: 7,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    overview,
                    if (!searching && blocked.isNotEmpty) ...[
                      const SizedBox(height: 16),
                      blockedSection,
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 24),
              Expanded(
                flex: 5,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    newHeader,
                    const SizedBox(height: 10),
                    ticketsSection,
                  ],
                ),
              ),
            ],
          );
          return RefreshIndicator(
            onRefresh: () async {
              context.read<TicketsBloc>().add(const TicketsRequested());
            },
            child: CustomScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              slivers: [
                SliverPadding(
                  padding: EdgeInsets.fromLTRB(
                    sidePadding,
                    10,
                    sidePadding,
                    24,
                  ),
                  sliver: SliverList.list(
                    children: [
                      const AppHeader(
                        actions: [NotificationBell(lucide: true), MenuButton()],
                      ),
                      const SizedBox(height: 14),
                      _DashboardSearch(
                        onChanged: (value) => setState(() => _query = value),
                      ),
                      const SizedBox(height: 22),
                      _SectionLine(
                        title: t('Vue d’ensemble'),
                        action: t('Voir plus'),
                        onTap: () => context.push('/stats'),
                      ),
                      const SizedBox(height: 10),
                      if (context.isDesktop && !searching) ...[
                        kpiRow,
                        const SizedBox(height: 12),
                        actions,
                        const SizedBox(height: 22),
                        desktopGrid,
                      ] else ...[
                        overview,
                        const SizedBox(height: 12),
                        actions,
                        if (!searching && blocked.isNotEmpty) ...[
                          const SizedBox(height: 22),
                          blockedSection,
                        ],
                        const SizedBox(height: 22),
                        newHeader,
                        const SizedBox(height: 10),
                        ticketsSection,
                      ],
                      if (searching && matchingTechs.isNotEmpty) ...[
                        const SizedBox(height: 18),
                        _SectionLine(title: t('Techniciens')),
                        const SizedBox(height: 8),
                        for (final tech in matchingTechs.take(20))
                          ListTile(
                            contentPadding: EdgeInsets.zero,
                            dense: true,
                            leading: const Icon(
                              LucideIcons.userRound,
                              size: 20,
                            ),
                            title: Text(
                              tech.name,
                              style: AppText.body(13, weight: FontWeight.w600),
                            ),
                            subtitle: Text(
                              tech.specialtiesText,
                              style: AppText.body(11, color: AppColors.mute),
                            ),
                            trailing: const Icon(
                              LucideIcons.chevronRight,
                              size: 17,
                            ),
                            onTap: () =>
                                context.push('/technicians/${tech.id}'),
                          ),
                      ],
                      if (searching &&
                          techniciansState.status == LoadStatus.failure)
                        TextButton(
                          onPressed: () => context.read<TechniciansBloc>().add(
                            const TechniciansRequested(),
                          ),
                          child: Text(
                            t(
                              'Impossible de charger les techniciens. Réessayer',
                            ),
                          ),
                        ),
                      const SizedBox(height: 30),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _DashboardSearch extends StatelessWidget {
  const _DashboardSearch({required this.onChanged});
  final ValueChanged<String> onChanged;
  @override
  Widget build(BuildContext context) => SizedBox(
    height: 44,
    child: TextField(
      onChanged: onChanged,
      style: AppText.body(13),
      decoration: InputDecoration(
        hintText: context.watch<SettingsCubit>().state.t('Rechercher...'),
        hintStyle: AppText.body(12, color: AppColors.mute),
        prefixIcon: const Icon(
          LucideIcons.search,
          size: 19,
          color: Color(0xff777777),
        ),
        filled: true,
        fillColor: const Color(0xfff5f5f5),
        contentPadding: EdgeInsets.zero,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(24),
          borderSide: BorderSide.none,
        ),
      ),
    ),
  );
}

class _SectionLine extends StatelessWidget {
  const _SectionLine({required this.title, this.action, this.onTap});
  final String title;
  final String? action;
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(
        child: Text(
          title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: AppText.body(14, weight: FontWeight.w700),
        ),
      ),
      if (action != null)
        InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 5, horizontal: 2),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  action!,
                  style: AppText.body(
                    11,
                    color: AppColors.mute,
                    weight: FontWeight.w600,
                  ),
                ),
                const Icon(
                  LucideIcons.chevronRight,
                  size: 14,
                  color: AppColors.mute,
                ),
              ],
            ),
          ),
        ),
    ],
  );
}

class _DashboardOverview extends StatelessWidget {
  const _DashboardOverview({
    required this.fresh,
    required this.active,
    required this.closed,
    required this.blocked,
    required this.stale,
  });
  final int fresh, active, closed, blocked;
  final bool stale;
  @override
  Widget build(BuildContext context) {
    final t = context.watch<SettingsCubit>().state.t;
    final total = fresh + active + closed;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xfffafafa),
        border: Border.all(color: const Color(0xffe8e8e8)),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        children: [
          Row(
            children: [
              SizedBox(
                width: 116,
                height: 116,
                child: CustomPaint(
                  painter: _DonutPainter(
                    fresh: fresh,
                    active: active,
                    closed: closed,
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        '$total',
                        style: AppText.display(23, weight: FontWeight.w700),
                      ),
                      Text(
                        t('Signalements'),
                        style: AppText.body(9, color: AppColors.mute),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  children: [
                    _Legend(
                      color: AppColors.brand,
                      label: t('À affecter'),
                      count: fresh,
                    ),
                    _Legend(
                      color: const Color(0xffb7b7b7),
                      label: t('En cours'),
                      count: active,
                    ),
                    _Legend(
                      color: const Color(0xff171717),
                      label: t('Clôturés'),
                      count: closed,
                    ),
                    _Legend(
                      color: blocked > 0
                          ? const Color(0xffdc2626)
                          : const Color(0xffd7d7d7),
                      label: t('Blocages'),
                      count: blocked,
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (stale) ...[
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerLeft,
              child: Text(
                t('Données enregistrées hors ligne'),
                style: AppText.body(10, color: AppColors.mute),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _Legend extends StatelessWidget {
  const _Legend({
    required this.color,
    required this.label,
    required this.count,
  });
  final Color color;
  final String label;
  final int count;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 5),
    child: Row(
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        const SizedBox(width: 7),
        Expanded(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppText.body(10.5),
          ),
        ),
        Text('$count', style: AppText.body(11, weight: FontWeight.w700)),
      ],
    ),
  );
}

class _DonutPainter extends CustomPainter {
  const _DonutPainter({
    required this.fresh,
    required this.active,
    required this.closed,
  });
  final int fresh, active, closed;
  @override
  void paint(Canvas canvas, Size size) {
    final rect = Rect.fromLTWH(6, 6, size.width - 12, size.height - 12);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 12;
    final total = fresh + active + closed;
    if (total == 0) {
      canvas.drawCircle(
        size.center(Offset.zero),
        rect.width / 2,
        paint..color = const Color(0xffe7e7e7),
      );
      return;
    }
    var start = -math.pi / 2;
    for (final entry in [
      (fresh, AppColors.brand),
      (active, const Color(0xffb7b7b7)),
      (closed, const Color(0xff171717)),
    ]) {
      final sweep = 2 * math.pi * entry.$1 / total;
      canvas.drawArc(rect, start, sweep, false, paint..color = entry.$2);
      start += sweep;
    }
  }

  @override
  bool shouldRepaint(covariant _DonutPainter old) =>
      old.fresh != fresh || old.active != active || old.closed != closed;
}

class _DashboardAction extends StatelessWidget {
  const _DashboardAction({
    required this.label,
    required this.icon,
    required this.onTap,
    this.yellow = false,
  });
  final String label;
  final IconData icon;
  final VoidCallback? onTap;
  final bool yellow;
  @override
  Widget build(BuildContext context) => Material(
    color: onTap == null
        ? const Color(0xffe5e5e5)
        : yellow
        ? AppColors.brand
        : const Color(0xfff2f2f2),
    borderRadius: BorderRadius.circular(10),
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: SizedBox(
        height: 45,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 18,
              color: onTap == null ? AppColors.mute : AppColors.ink,
            ),
            const SizedBox(width: 7),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppText.body(
                  12,
                  weight: FontWeight.w600,
                  color: onTap == null ? AppColors.mute : AppColors.ink,
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class _DashboardTicket extends StatelessWidget {
  const _DashboardTicket(this.ticket);
  final Ticket ticket;
  @override
  Widget build(BuildContext context) {
    final image = ticket.photos.isNotEmpty
        ? ticket.photos.first
        : ticket.photoUrl;
    final fallback = Container(
      color: const Color(0xfff4f4f5),
      child: Icon(
        _categoryIcon(ticket.categoryIcon, ticket.categoryArt),
        color: const Color(0xff52525b),
        size: 25,
      ),
    );
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: () => context.push('/ticket/${ticket.id}'),
          child: Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              border: Border.all(color: const Color(0xffe8e8e8)),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: SizedBox(
                    width: 58,
                    height: 58,
                    child: image.isEmpty
                        ? fallback
                        : Image.network(
                            image,
                            fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) => fallback,
                            loadingBuilder: (_, child, progress) =>
                                progress == null ? child : fallback,
                          ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              ticket.code,
                              style: AppText.body(10, color: AppColors.mute),
                            ),
                          ),
                          Text(
                            _dashboardDate(
                              ticket.createdAt,
                              context.watch<SettingsCubit>().state.language ==
                                  'en',
                            ),
                            style: AppText.body(10, color: AppColors.mute),
                          ),
                        ],
                      ),
                      const SizedBox(height: 3),
                      Text(
                        ticket.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppText.body(12.5, weight: FontWeight.w700),
                      ),
                      const SizedBox(height: 3),
                      Row(
                        children: [
                          const Icon(
                            LucideIcons.mapPin,
                            size: 12,
                            color: AppColors.mute,
                          ),
                          const SizedBox(width: 3),
                          Expanded(
                            child: Text(
                              '${ticket.placeName}${ticket.room.isEmpty ? '' : ' · ${ticket.room}'}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppText.body(10, color: AppColors.mute),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 5),
                const Icon(LucideIcons.chevronRight, size: 17),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

IconData _categoryIcon(String key, String art) {
  final name = '$key $art'.toLowerCase();
  if (name.contains('electric') || name.contains('zap')) {
    return LucideIcons.zap;
  }
  if (name.contains('water') ||
      name.contains('drop') ||
      name.contains('plomb')) {
    return LucideIcons.droplets;
  }
  if (name.contains('computer') || name.contains('monitor')) {
    return LucideIcons.monitor;
  }
  if (name.contains('wifi') ||
      name.contains('network') ||
      name.contains('internet')) {
    return LucideIcons.wifi;
  }
  if (name.contains('furniture') || name.contains('armchair')) {
    return LucideIcons.armchair;
  }
  if (name.contains('building') || name.contains('infrastructure')) {
    return LucideIcons.building2;
  }
  if (name.contains('clim') || name.contains('wind') || name.contains('snow')) {
    return LucideIcons.wind;
  }
  if (name.contains('light') || name.contains('bulb')) {
    return LucideIcons.lightbulb;
  }
  if (name.contains('lock') || name.contains('door')) {
    return LucideIcons.lockKeyhole;
  }
  return LucideIcons.wrench;
}

String _dashboardDate(DateTime date, bool english) {
  final local = date.toLocal();
  final now = DateTime.now();
  final day = DateTime(local.year, local.month, local.day);
  final today = DateTime(now.year, now.month, now.day);
  final time =
      '${local.hour.toString().padLeft(2, '0')}:${local.minute.toString().padLeft(2, '0')}';
  if (day == today) return time;
  if (day == today.subtract(const Duration(days: 1))) {
    return '${english ? 'Yesterday' : 'Hier'}, $time';
  }
  const fr = [
    'janv.',
    'févr.',
    'mars',
    'avr.',
    'mai',
    'juin',
    'juil.',
    'août',
    'sept.',
    'oct.',
    'nov.',
    'déc.',
  ];
  const en = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];
  return '${local.day.toString().padLeft(2, '0')} ${(english ? en : fr)[local.month - 1]}${local.year == now.year ? '' : ' ${local.year}'}';
}

class _BlockedRow extends StatelessWidget {
  const _BlockedRow(this.ticket);
  final Ticket ticket;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Material(
      color: const Color(0xfffef2f2),
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: () => context.push('/ticket/${ticket.id}'),
        child: Container(
          padding: const EdgeInsets.all(11),
          decoration: BoxDecoration(
            border: Border.all(color: const Color(0xfffecaca)),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Row(
            children: [
              const Icon(
                LucideIcons.triangleAlert,
                size: 20,
                color: Color(0xffdc2626),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${ticket.code} · ${ticket.title}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.body(
                        11.5,
                        weight: FontWeight.w700,
                        color: const Color(0xffb42323),
                      ),
                    ),
                    if (ticket.technician != null)
                      Text(
                        ticket.technician!.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppText.body(10.5, color: AppColors.mute),
                      ),
                  ],
                ),
              ),
              const Icon(
                LucideIcons.chevronRight,
                size: 17,
                color: Color(0xffdc2626),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
