import '../widgets/manager_empty_state.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/responsive/responsive.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text.dart';
import '../../../../core/widgets/fx_layout.dart';
import '../../../../core/widgets/fx_states.dart';
import '../../../notifications/presentation/bloc/notifications_bloc.dart'
    show LoadStatus;
import '../../../notifications/presentation/widgets/notification_bell.dart';
import '../../../profile/presentation/cubit/settings_cubit.dart';
import '../../domain/entities/ticket.dart';
import '../bloc/tickets_bloc.dart';
import '../widgets/manager_list_controls.dart';
import '../widgets/manager_menu_button.dart';
import '../widgets/manager_ticket_tile.dart';

class ManagerInterventionsPage extends StatefulWidget {
  const ManagerInterventionsPage({super.key});
  @override
  State<ManagerInterventionsPage> createState() =>
      _ManagerInterventionsPageState();
}

class _ManagerInterventionsPageState extends State<ManagerInterventionsPage> {
  String _query = '';
  ManagerFilters _filter = const ManagerFilters();
  int _tab = 0;
  @override
  Widget build(BuildContext context) {
    final t = context.watch<SettingsCubit>().state.t;
    return SafeArea(
      bottom: false,
      child: BlocBuilder<TicketsBloc, TicketsState>(
        builder: (context, state) {
          final technicians =
              state.items
                  .where((x) => x.technician != null)
                  .map((x) => 'Technicien : ${x.technician!.name}')
                  .toSet()
                  .toList()
                ..sort();
          final places =
              state.items
                  .map((x) => 'Bâtiment : ${x.placeName}')
                  .toSet()
                  .toList()
                ..sort();
          final source = state.items
              .where(
                (x) => switch (_tab) {
                  0 => x.isActive && !x.isBlocked,
                  1 => x.isActive && x.isBlocked,
                  _ => x.isClosed,
                },
              )
              .where(_filter.matches);
          final list = newestFirst(filterTickets(source, query: _query));
          return RefreshIndicator(
            onRefresh: () async {
              context.read<TicketsBloc>().add(const TicketsRequested());
            },
            child: CustomScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              slivers: [
                SliverColumn(
                  max: 1100,
                  children: [
                    const SizedBox(height: 10),
                    TitleHeader(
                      t('Interventions'),
                      titleColor: const Color(0xFF666666),
                      titleSize: 17,
                      titleWeight: FontWeight.w700,
                      titleLetterSpacing: 0,
                      actions: const [
                        NotificationBell(lucide: true),
                        MenuButton(),
                      ],
                    ),
                    const SizedBox(height: 16),
                    ManagerTabs(
                      labels: const ['Actives', 'Bloquées', 'Clôturées'],
                      index: _tab,
                      onChanged: (value) => setState(() => _tab = value),
                    ),
                    const SizedBox(height: 18),
                    ManagerSearch(
                      onChanged: (value) => setState(() => _query = value),
                      filterActive: _filter.isActive,
                      onFilter: () async {
                        final value = await managerChooseFilter(
                          context,
                          title: 'Filtrer les interventions',
                          values: [
                            ...technicians,
                            ...places,
                            for (final status in TicketStatus.values)
                              'Statut : ${status.label}',
                            ...state.items
                                .map((x) => 'Catégorie : ${x.categoryName}')
                                .toSet(),
                          ],
                          selected: _filter,
                        );
                        if (value != null && context.mounted) {
                          setState(() => _filter = value);
                        }
                      },
                    ),
                    const SizedBox(height: 20),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            [
                              'Missions actives',
                              'Missions bloquées',
                              'Missions clôturées',
                            ][_tab],
                            style: AppText.body(13, weight: FontWeight.w700),
                          ),
                        ),
                        Text(
                          '${list.length} résultat${list.length > 1 ? 's' : ''}',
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
                    else if (list.isEmpty)
                      const ManagerEmptyState()
                    else
                      SplitList(
                        columns: context.listColumns,
                        itemCount: list.length,
                        itemBuilder: (i) => ManagerTicketTile(
                          ticket: list[i],
                          intervention: true,
                        ),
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
