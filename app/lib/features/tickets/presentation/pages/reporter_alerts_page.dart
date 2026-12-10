import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/icons/management_icons.dart';
import '../../../../core/theme/app_text.dart';
import '../../../../core/widgets/fx_button.dart';
import '../../../../core/widgets/fx_layout.dart';
import '../../../../core/widgets/fx_states.dart';
import '../../../categories/presentation/bloc/categories_bloc.dart';
import '../../../notifications/presentation/widgets/notification_bell.dart';
import '../../../profile/presentation/cubit/settings_cubit.dart';
import '../../domain/entities/ticket.dart';
import '../bloc/tickets_bloc.dart';
import '../widgets/ticket_card.dart';

class ReporterAlertsPage extends StatefulWidget {
  const ReporterAlertsPage({super.key});

  @override
  State<ReporterAlertsPage> createState() => _ReporterAlertsPageState();
}

class _ReporterAlertsPageState extends State<ReporterAlertsPage> {
  bool _mine = true;
  String _query = '';
  TicketStatus? _status;
  String? _categoryId;
  final _search = TextEditingController();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  String get _title => switch (_status) {
    null => 'Tous les signalements',
    TicketStatus.fresh => 'Nouveaux signalements',
    TicketStatus.assigned => 'Signalements affectés',
    TicketStatus.inProgress => 'Signalements en cours',
    TicketStatus.closed => 'Signalements clôturés',
  };

  @override
  Widget build(BuildContext context) {
    final t = context.watch<SettingsCubit>().state.t;
    final categories = context.watch<CategoriesBloc>().state.items;
    return BlocBuilder<TicketsBloc, TicketsState>(
      builder: (context, state) {
        final source = state.items.where(
          (ticket) => _mine ? ticket.isOwn : (ticket.isPublic && !ticket.isOwn),
        );
        final list = newestFirst(
          filterTickets(
            source,
            status: _status,
            categoryId: _categoryId,
            query: _query,
          ),
        );
        final count = list.length;
        return SafeArea(
          bottom: false,
          child: RefreshIndicator(
            onRefresh: () async {
              context.read<TicketsBloc>().add(const TicketsRequested());
              await Future<void>.delayed(const Duration(milliseconds: 600));
            },
            child: CustomScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              slivers: [
                SliverColumn(
                  children: [
                    const SizedBox(height: 10),
                    TitleHeader(
                      t('Activité'),
                      actions: const [NotificationBell()],
                    ),
                    const SizedBox(height: 18),
                    _ActivityTabs(
                      mine: _mine,
                      onChanged: (mine) => setState(() {
                        _mine = mine;
                        _query = '';
                        _search.clear();
                      }),
                    ),
                    const SizedBox(height: 20),
                    Row(
                      children: [
                        Expanded(
                          child: SizedBox(
                            height: 42,
                            child: TextField(
                              controller: _search,
                              onChanged: (value) =>
                                  setState(() => _query = value),
                              style: AppText.body(14),
                              decoration: InputDecoration(
                                hintText: t('Rechercher...'),
                                hintStyle: AppText.body(
                                  14,
                                  color: const Color(0xFF777777),
                                ),
                                prefixIcon: const Icon(
                                  Icons.search_rounded,
                                  size: 21,
                                  color: Color(0xFF666666),
                                ),
                                contentPadding: EdgeInsets.zero,
                                filled: true,
                                fillColor: const Color(0xFFF5F5F5),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(30),
                                  borderSide: const BorderSide(
                                    color: Color(0xFFE5E5E5),
                                  ),
                                ),
                                enabledBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(30),
                                  borderSide: const BorderSide(
                                    color: Color(0xFFE5E5E5),
                                  ),
                                ),
                                focusedBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(30),
                                  borderSide: const BorderSide(
                                    color: Color(0xFFBDBDBD),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        PopupMenuButton<String>(
                          tooltip: t('Filtrer les signalements'),
                          position: PopupMenuPosition.under,
                          offset: const Offset(0, 4),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                          color: Colors.white,
                          onSelected: (value) => setState(() {
                            if (value.startsWith('status:')) {
                              final key = value.substring(7);
                              _status = key == 'all'
                                  ? null
                                  : TicketStatus.values.firstWhere(
                                      (status) => status.api == key,
                                    );
                            } else if (value.startsWith('category:')) {
                              final key = value.substring(9);
                              _categoryId = key == 'all' ? null : key;
                            }
                          }),
                          itemBuilder: (_) => [
                            for (final status in <TicketStatus?>[
                              null,
                              ...TicketStatus.values,
                            ])
                              PopupMenuItem<String>(
                                value: 'status:${status?.api ?? 'all'}',
                                child: _FilterOption(
                                  label: t(status?.label ?? 'Tous'),
                                  selected: _status == status,
                                ),
                              ),
                            if (categories.isNotEmpty) ...[
                              const PopupMenuDivider(),
                              PopupMenuItem<String>(
                                value: 'category:all',
                                child: _FilterOption(
                                  label: t('Toutes les catégories'),
                                  selected: _categoryId == null,
                                ),
                              ),
                              for (final category in categories)
                                PopupMenuItem<String>(
                                  value: 'category:${category.id}',
                                  child: _FilterOption(
                                    label: category.name,
                                    selected: _categoryId == category.id,
                                  ),
                                ),
                            ],
                          ],
                          child: const SizedBox(
                            width: 44,
                            height: 44,
                            child: Center(
                              child: FixitFilterIcon(size: 27),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 26),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          t(_title),
                          style: AppText.display(15, weight: FontWeight.w700),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '$count ${count > 1 ? t('résultats') : t('résultat')}',
                          style: AppText.body(
                            13,
                            color: const Color(0xFF777777),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    const Divider(height: 1, color: Color(0xFFE5E5E5)),
                    const SizedBox(height: 12),
                  ],
                ),
                TicketSliver(
                  items: list,
                  compact: true,
                  status: state.status,
                  onRetry: () =>
                      context.read<TicketsBloc>().add(const TicketsRequested()),
                  empty: EmptyState(
                    title: t('Aucun signalement'),
                    text: t('Aucun résultat avec ces filtres.'),
                    icon: 'list',
                    bubbleColor: const Color(0xFFFFF3CC),
                    action: _mine
                        ? FxButton(
                            label: t('Créer un signalement'),
                            icon: 'plus',
                            small: true,
                            onPressed: () => context.push('/report'),
                          )
                        : null,
                  ),
                ),
                const SliverToBoxAdapter(child: SizedBox(height: 110)),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _FilterOption extends StatelessWidget {
  const _FilterOption({required this.label, required this.selected});
  final String label;
  final bool selected;
  @override
  Widget build(BuildContext context) => Container(
    constraints: const BoxConstraints(minWidth: 150),
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
    decoration: BoxDecoration(
      color: selected ? const Color(0xFFFFF3CC) : Colors.transparent,
      borderRadius: BorderRadius.circular(12),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Expanded(
          child: Text(label, style: AppText.body(14, weight: FontWeight.w600)),
        ),
        if (selected)
          const Icon(Icons.check_rounded, size: 19, color: Colors.black),
      ],
    ),
  );
}

class _ActivityTabs extends StatelessWidget {
  const _ActivityTabs({required this.mine, required this.onChanged});
  final bool mine;
  final ValueChanged<bool> onChanged;
  @override
  Widget build(BuildContext context) => Row(
    children: [
      for (final entry in [(true, 'Mes signalements'), (false, 'Campus')]) ...[
        if (!entry.$1) const SizedBox(width: 10),
        Expanded(
          child: InkWell(
            onTap: () => onChanged(entry.$1),
            borderRadius: BorderRadius.circular(30),
            child: Column(
              children: [
                AnimatedContainer(
                  duration: const Duration(milliseconds: 220),
                  height: 42,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: mine == entry.$1
                        ? const Color(0xFFFFF3CC)
                        : const Color(0xFFF3F3F3),
                    borderRadius: BorderRadius.circular(30),
                  ),
                  child: Text(
                    context.watch<SettingsCubit>().state.t(entry.$2),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.body(
                      14,
                      weight: FontWeight.w700,
                      color: mine == entry.$1
                          ? Colors.black
                          : const Color(0xFF666666),
                    ),
                  ),
                ),
                const SizedBox(height: 5),
                AnimatedContainer(
                  duration: const Duration(milliseconds: 220),
                  height: 3,
                  decoration: BoxDecoration(
                    color: mine == entry.$1
                        ? AppColors.brand
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(3),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    ],
  );
}
