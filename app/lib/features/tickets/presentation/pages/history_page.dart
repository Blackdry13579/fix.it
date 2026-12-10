import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/widgets/fx_layout.dart';
import '../../../../core/widgets/fx_states.dart';
import '../bloc/tickets_bloc.dart';
import '../widgets/ticket_card.dart';

/// Historique du demandeur : tous ses signalements et le nombre de problèmes réglés.
class HistoryPage extends StatelessWidget {
  const HistoryPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: BlocBuilder<TicketsBloc, TicketsState>(
          builder: (context, s) {
            final mine = newestFirst(s.items.where((t) => t.isOwn));
            final done = mine.where((t) => t.isClosed).length;
            return PageColumn(
              max: 760,
              children: [
                const FxTopBar(title: 'Mon historique'),
                KpiRow(
                  left: Kpi(
                    title: 'Signalements',
                    icon: 'list',
                    caption: 'depuis l’inscription',
                    count: mine.length,
                  ),
                  right: Kpi(
                    title: 'Clôturés',
                    icon: 'check',
                    caption: 'problèmes réglés',
                    count: done,
                  ),
                ),
                const SizedBox(height: 6),
                if (mine.isEmpty)
                  const EmptyState(
                    title: 'Aucun signalement',
                    text: 'Vos signalements apparaîtront ici.',
                  )
                else
                  TicketColumn(items: mine),
              ],
            );
          },
        ),
      ),
    );
  }
}
