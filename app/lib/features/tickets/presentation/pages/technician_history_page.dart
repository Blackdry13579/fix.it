import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text.dart';
import '../../../../core/widgets/fx_layout.dart';
import '../../../../core/widgets/fx_states.dart';
import '../../../auth/presentation/bloc/auth_bloc.dart';
import '../../../notifications/presentation/bloc/notifications_bloc.dart'
    show LoadStatus;
import '../../../notifications/presentation/widgets/notification_bell.dart';
import '../../../profile/presentation/cubit/settings_cubit.dart';
import '../../domain/entities/ticket.dart';
import '../bloc/tickets_bloc.dart';
import '../widgets/technician_ticket_tile.dart';

class TechnicianHistoryPage extends StatelessWidget {
  const TechnicianHistoryPage({super.key});
  @override
  Widget build(BuildContext context) {
    final tr = context.watch<SettingsCubit>().state.t;
    final auth = context.watch<AuthBloc>().state;
    final me = auth is AuthLoggedIn ? auth.user.id : '';
    bool mine(Ticket ticket) =>
        ticket.technician == null || ticket.technician!.id == me;
    return SafeArea(
      bottom: false,
      child: BlocBuilder<TicketsBloc, TicketsState>(
        builder: (context, state) {
          final done = newestFirst(
            state.items.where((item) => item.isClosed && mine(item)),
          );
          return RefreshIndicator(
            onRefresh: () async =>
                context.read<TicketsBloc>().add(const TicketsRequested()),
            child: PageColumn(
              max: 1000,
              children: [
                const SizedBox(height: 10),
                TitleHeader(
                  tr('Historique'),
                  titleSize: 17,
                  titleWeight: FontWeight.w700,
                  titleLetterSpacing: 0,
                  titleColor: const Color(0xFF666666),
                  actions: const [NotificationBell(lucide: true)],
                ),
                const SizedBox(height: 15),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        tr('Interventions clôturées'),
                        style: AppText.body(13, weight: FontWeight.w700),
                      ),
                    ),
                    Text(
                      '${done.length} ${tr(done.length > 1 ? 'résultats' : 'résultat')}',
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
                else if (done.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 36),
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
                              LucideIcons.clipboardCheck,
                              size: 27,
                              color: Color(0xFFC9A526),
                            ),
                          ),
                          const SizedBox(height: 12),
                          Text(
                            tr('Aucune intervention'),
                            style: AppText.body(13, weight: FontWeight.w700),
                          ),
                          const SizedBox(height: 5),
                          Text(
                            tr('Vos interventions clôturées apparaîtront ici.'),
                            textAlign: TextAlign.center,
                            style: AppText.body(11, color: AppColors.mute),
                          ),
                        ],
                      ),
                    ),
                  )
                else
                  for (final ticket in done)
                    TechnicianTicketTile(ticket: ticket),
              ],
            ),
          );
        },
      ),
    );
  }
}
