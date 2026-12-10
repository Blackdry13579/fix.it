import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/icons/app_icon.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text.dart';
import '../../../../core/widgets/fx_button.dart';
import '../../../../core/widgets/fx_chip.dart';
import '../../../../core/widgets/fx_field.dart';
import '../../../../core/widgets/fx_layout.dart';
import '../../../notifications/presentation/widgets/notification_bell.dart';
import '../../../profile/presentation/cubit/settings_cubit.dart';
import '../bloc/tickets_bloc.dart';
import '../widgets/ticket_card.dart';

/// Accueil du demandeur : bandeau « Signaler une panne » + pannes visibles par tout le campus.
class ReporterHomePage extends StatefulWidget {
  const ReporterHomePage({super.key});

  @override
  State<ReporterHomePage> createState() => _ReporterHomePageState();
}

class _ReporterHomePageState extends State<ReporterHomePage> {
  late final TextEditingController _search;
  bool _recent = true;
  bool _showSearch = false;

  @override
  void initState() {
    super.initState();
    _search = TextEditingController(
      text: context.read<TicketsBloc>().state.query,
    );
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = context.watch<SettingsCubit>().state.t;
    return BlocBuilder<TicketsBloc, TicketsState>(
      builder: (context, s) {
        final campus = s.items.where(
          (t) => t.isPublic && (_recent ? !t.isClosed : t.isClosed),
        );
        final list = newestFirst(
          filterTickets(campus, query: s.query),
        ).take(8).toList();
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
                    AppHeader(
                      actions: [
                        FxIconButton(
                          icon: 'search',
                          tooltip: 'Rechercher',
                          onPressed: () =>
                              setState(() => _showSearch = !_showSearch),
                        ),
                        const NotificationBell(),
                      ],
                    ),
                    if (_showSearch) ...[
                      const SizedBox(height: 8),
                      FxSearchField(
                        compact: true,
                        hint: 'Chercher une panne, un lieu…',
                        controller: _search,
                        onChanged: (value) => context.read<TicketsBloc>().add(
                          TicketsSearchChanged(value),
                        ),
                      ),
                    ],
                    const SizedBox(height: 20),
                    const _ReportBanner(),
                    const SizedBox(height: 18),
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              t('Au campus'),
                              style: AppText.display(19),
                            ),
                          ),
                          Container(
                            width: 1,
                            height: 20,
                            color: const Color(0xFFDADADA),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.end,
                              children: [
                                const Icon(
                                  LucideIcons.megaphone,
                                  size: 18,
                                  color: AppColors.brand,
                                ),
                                const SizedBox(width: 7),
                                Flexible(
                                  child: Text(
                                    t('Signalement Public'),
                                    textAlign: TextAlign.end,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: AppText.body(
                                      13,
                                      weight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    FxChipRow(
                      chips: [
                        FxChip(
                          label: t('Récents'),
                          selected: _recent,
                          onTap: () => setState(() => _recent = true),
                        ),
                        FxChip(
                          label: t('Clôturés'),
                          selected: !_recent,
                          onTap: () => setState(() => _recent = false),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                  ],
                ),
                TicketSliver(
                  items: list,
                  compact: true,
                  status: s.status,
                  onRetry: () =>
                      context.read<TicketsBloc>().add(const TicketsRequested()),
                  empty: const _HomeEmpty(),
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

class _ReportBanner extends StatelessWidget {
  const _ReportBanner();

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(3.5),
    child: SizedBox(
      height: 164 * MediaQuery.textScalerOf(context).scale(1).clamp(1.0, 1.5),
      child: Stack(
        fit: StackFit.expand,
        children: [
          Image.asset(
            'assets/images/campus_maintenance.png',
            fit: BoxFit.cover,
          ),
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  Colors.white.withValues(alpha: .91),
                  Colors.white.withValues(alpha: .6),
                  Colors.transparent,
                ],
                stops: const [0, .46, .78],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(0, 14, 14, 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: 200,
                  child: Text(
                    context.watch<SettingsCubit>().state.t(
                      'Une panne sur\nle campus ?',
                    ),
                    style: AppText.display(
                      19,
                      height: 1.12,
                      weight: FontWeight.w800,
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                SizedBox(
                  width: 185,
                  child: Text(
                    context.watch<SettingsCubit>().state.t(
                      'Position et panne, c’est envoyé en 1 minute.',
                    ),
                    style: AppText.body(
                      11.5,
                      height: 1.2,
                      color: AppColors.ink2,
                    ),
                  ),
                ),
                const Spacer(),
                Material(
                  color: AppColors.brand,
                  borderRadius: BorderRadius.circular(28),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(28),
                    onTap: () => context.push('/report'),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 17,
                        vertical: 8,
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            context.watch<SettingsCubit>().state.t(
                              'Signaler une panne',
                            ),
                            style: AppText.body(12, weight: FontWeight.w700),
                          ),
                          const SizedBox(width: 13),
                          const AppIcon(
                            'arrowr',
                            size: 17,
                            color: AppColors.ink,
                            strokeWidth: 2.2,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}

class _HomeEmpty extends StatelessWidget {
  const _HomeEmpty();
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 26),
    child: Column(
      children: [
        SizedBox(
          width: 130,
          height: 110,
          child: SvgPicture.string(_emptyIllustration),
        ),
        const SizedBox(height: 12),
        Text(
          context.watch<SettingsCubit>().state.t('Rien pour le moment'),
          textAlign: TextAlign.center,
          style: AppText.display(18),
        ),
        const SizedBox(height: 6),
        Text(
          context.watch<SettingsCubit>().state.t(
            'Aucun signalement ne correspond.',
          ),
          textAlign: TextAlign.center,
          style: AppText.body(14, color: AppColors.ink2),
        ),
      ],
    ),
  );
}

const _emptyIllustration =
    '''<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 130 110">
<path fill="#fcf8ea" d="M14 42C20 12 47 10 65 8c23-4 38 9 41 28 3 20 29 30 18 54-10 23-32 14-59 8C35 91 6 80 14 42Z"/>
<g fill="none" stroke="#aaa" stroke-width="3.5" stroke-linecap="round" stroke-linejoin="round"><rect x="37" y="24" width="59" height="67" rx="5"/><path d="M52 24v-3a14 14 0 0 1 28 0v3h4v8H48v-8z M49 47l4 4 7-8 M67 47h17 M49 64l4 4 7-8 M67 64h12"/></g>
<circle cx="93" cy="82" r="18" fill="#ffbd00"/><path d="m85 82 5 5 11-12" fill="none" stroke="#504829" stroke-width="3.5" stroke-linecap="round" stroke-linejoin="round"/>
</svg>''';
