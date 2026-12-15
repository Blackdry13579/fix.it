import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../app_constants.dart';
import '../../../../core/responsive/responsive.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text.dart';
import '../../../../core/widgets/fx_field.dart';
import '../../../../core/widgets/fx_layout.dart';
import '../../../../core/widgets/fx_states.dart';
import '../../../notifications/presentation/bloc/notifications_bloc.dart'
    show LoadStatus;
import '../../../notifications/presentation/widgets/notification_bell.dart';
import '../../../profile/presentation/cubit/settings_cubit.dart';
import '../../domain/entities/ticket.dart';
import '../bloc/tickets_bloc.dart';
import '../widgets/manager_list_controls.dart';
import '../widgets/technician_ticket_tile.dart';

class TechnicianHomePage extends StatefulWidget {
  const TechnicianHomePage({super.key});
  @override
  State<TechnicianHomePage> createState() => _TechnicianHomePageState();
}

class _TechnicianHomePageState extends State<TechnicianHomePage> {
  String _query = '';
  @override
  Widget build(BuildContext context) {
    final tr = context.watch<SettingsCubit>().state.t;
    return SafeArea(
      bottom: false,
      child: BlocBuilder<TicketsBloc, TicketsState>(
        builder: (context, state) {
          final active = state.items.where((t) => t.isActive).length;
          final closed = state.items.where((t) => t.isClosed).length;
          final jobs =
              newestFirst(
                filterTickets(
                  state.items.where((t) => t.isActive),
                  query: _query,
                ),
              )..sort((a, b) {
                final urgent =
                    (b.priority == Priority.urgent ? 1 : 0) -
                    (a.priority == Priority.urgent ? 1 : 0);
                return urgent != 0
                    ? urgent
                    : b.createdAt.compareTo(a.createdAt);
              });
          return RefreshIndicator(
            onRefresh: () async =>
                context.read<TicketsBloc>().add(const TicketsRequested()),
            child: CustomScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              slivers: [
                SliverColumn(
                  children: [
                    const SizedBox(height: 10),
                    const AppHeader(actions: [NotificationBell(lucide: true)]),
                    const SizedBox(height: 12),
                    FxSearchField(
                      compact: true,
                      hint: tr('Rechercher...'),
                      onChanged: (value) => setState(() => _query = value),
                    ),
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.all(15),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        border: Border.all(color: AppColors.line),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  tr('Charge actuelle'),
                                  style: AppText.body(
                                    14,
                                    weight: FontWeight.w700,
                                  ),
                                ),
                              ),
                              Text(
                                '$active / $kMaxActive',
                                style: AppText.body(
                                  13,
                                  weight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(4),
                            child: LinearProgressIndicator(
                              value: (active / kMaxActive).clamp(0.0, 1.0),
                              minHeight: 6,
                              backgroundColor: const Color(0xFFF0F0F0),
                              color: AppColors.brand,
                            ),
                          ),
                          const SizedBox(height: 9),
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  '$active ${tr('actives')} · $closed ${tr('clôturées')}',
                                  style: AppText.body(
                                    11,
                                    color: AppColors.ink2,
                                  ),
                                ),
                              ),
                              Text(
                                tr(
                                  active >= kMaxActive
                                      ? 'Occupé'
                                      : 'Disponible',
                                ),
                                style: AppText.body(
                                  11,
                                  weight: FontWeight.w600,
                                  color: active >= kMaxActive
                                      ? const Color(0xFFB73B35)
                                      : const Color(0xFF258452),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            tr('Mes interventions'),
                            style: AppText.body(14, weight: FontWeight.w700),
                          ),
                        ),
                        TextButton(
                          onPressed: () => context.go('/my-reports'),
                          child: Text(
                            tr('Voir tout'),
                            style: AppText.body(11, color: AppColors.ink2),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 5),
                    if ((state.status == LoadStatus.initial ||
                            state.status == LoadStatus.loading) &&
                        state.items.isEmpty)
                      const SkeletonCard()
                    else if (state.status == LoadStatus.failure &&
                        state.items.isEmpty)
                      ErrorState(
                        onRetry: () => context.read<TicketsBloc>().add(
                          const TicketsRequested(),
                        ),
                      )
                    else if (jobs.isEmpty)
                      _TechnicianEmpty(
                        title: tr('Aucune intervention'),
                        message: tr(
                          _query.trim().isEmpty
                              ? 'Vos prochaines interventions apparaîtront ici.'
                              : 'Aucun résultat avec ces filtres.',
                        ),
                      )
                    else
                      for (final ticket in jobs)
                        TechnicianTicketTile(ticket: ticket),
                    const SizedBox(height: 24),
                  ],
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class TechnicianJobsPage extends StatefulWidget {
  const TechnicianJobsPage({super.key});
  @override
  State<TechnicianJobsPage> createState() => _TechnicianJobsPageState();
}

class _TechnicianJobsPageState extends State<TechnicianJobsPage> {
  String _query = '';
  int _tab = 0;
  ManagerFilters _filters = const ManagerFilters();
  @override
  Widget build(BuildContext context) {
    final tr = context.watch<SettingsCubit>().state.t;
    return SafeArea(
      bottom: false,
      child: BlocBuilder<TicketsBloc, TicketsState>(
        builder: (context, state) {
          final source = state.items
              .where(
                (item) => switch (_tab) {
                  0 => item.isActive && !item.isBlocked,
                  1 => item.isActive && item.isBlocked,
                  _ => item.isClosed,
                },
              )
              .where(_filters.matches);
          final jobs = newestFirst(filterTickets(source, query: _query));
          return RefreshIndicator(
            onRefresh: () async =>
                context.read<TicketsBloc>().add(const TicketsRequested()),
            child: CustomScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              slivers: [
                SliverColumn(
                  children: [
                    const SizedBox(height: 10),
                    TitleHeader(
                      tr('Interventions'),
                      titleColor: const Color(0xFF666666),
                      titleSize: 17,
                      titleWeight: FontWeight.w700,
                      titleLetterSpacing: 0,
                      actions: const [NotificationBell(lucide: true)],
                    ),
                    const SizedBox(height: 16),
                    ManagerTabs(
                      radius: 14,
                      labels: [tr('Actives'), tr('Bloquées'), tr('Clôturées')],
                      index: _tab,
                      onChanged: (value) => setState(() => _tab = value),
                    ),
                    const SizedBox(height: 16),
                    ManagerSearch(
                      hint: tr('Rechercher...'),
                      filterTooltip: tr('Filtres'),
                      onChanged: (value) => setState(() => _query = value),
                      filterActive: _filters.isActive,
                      onFilter: () async {
                        final selected = await managerChooseFilter(
                          context,
                          title: tr('Filtrer les interventions'),
                          values: [
                            ...state.items
                                .map((x) => 'Bâtiment : ${x.placeName}')
                                .toSet(),
                            ...state.items
                                .map((x) => 'Catégorie : ${x.categoryName}')
                                .toSet(),
                            for (final priority in Priority.values)
                              'Priorité : ${priority.label}',
                          ],
                          selected: _filters,
                        );
                        if (selected != null && context.mounted) {
                          setState(() => _filters = selected);
                        }
                      },
                    ),
                    const SizedBox(height: 18),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            tr(
                              [
                                'Missions actives',
                                'Missions bloquées',
                                'Missions clôturées',
                              ][_tab],
                            ),
                            style: AppText.body(13, weight: FontWeight.w700),
                          ),
                        ),
                        Text(
                          '${jobs.length} ${tr(jobs.length > 1 ? 'résultats' : 'résultat')}',
                          style: AppText.body(11, color: AppColors.mute),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    if ((state.status == LoadStatus.initial ||
                            state.status == LoadStatus.loading) &&
                        state.items.isEmpty)
                      const SkeletonCard()
                    else if (state.status == LoadStatus.failure &&
                        state.items.isEmpty)
                      ErrorState(
                        onRetry: () => context.read<TicketsBloc>().add(
                          const TicketsRequested(),
                        ),
                      )
                    else if (jobs.isEmpty)
                      _TechnicianEmpty(
                        title: tr('Aucune intervention'),
                        message: tr('Aucun résultat avec ces filtres.'),
                      )
                    else
                      SplitList(
                        columns: context.listColumns,
                        itemCount: jobs.length,
                        itemBuilder: (i) =>
                            TechnicianTicketTile(ticket: jobs[i]),
                      ),
                    const SizedBox(height: 24),
                  ],
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _TechnicianEmpty extends StatelessWidget {
  const _TechnicianEmpty({required this.title, required this.message});
  final String title, message;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 34),
    child: Center(
      child: Column(
        children: [
          Container(
            width: 58,
            height: 58,
            decoration: BoxDecoration(
              color: const Color(0xFFFFF5D3),
              borderRadius: BorderRadius.circular(18),
            ),
            child: const Icon(
              LucideIcons.clipboardList,
              size: 27,
              color: Color(0xFFC9A526),
            ),
          ),
          const SizedBox(height: 12),
          Text(title, style: AppText.body(13, weight: FontWeight.w700)),
          const SizedBox(height: 5),
          Text(
            message,
            textAlign: TextAlign.center,
            style: AppText.body(11, color: AppColors.mute),
          ),
        ],
      ),
    ),
  );
}
