import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:fixit_app/core/responsive/responsive.dart';
import 'package:fixit_app/core/widgets/fx_layout.dart';
import 'package:fixit_app/features/tickets/presentation/widgets/ticket_card.dart';
import 'package:fixit_app/features/notifications/presentation/bloc/notifications_bloc.dart'
    show LoadStatus;
import 'package:fixit_app/features/tickets/domain/entities/ticket.dart';

import 'helpers/fixtures.dart';

class _ResponsiveProbe extends StatelessWidget {
  const _ResponsiveProbe();

  @override
  Widget build(BuildContext context) => Text(
    '${context.isPhone}/${context.isTablet}/${context.isDesktop}/${context.gridColumns}',
    textDirection: TextDirection.ltr,
  );
}

void main() {
  testWidgets('les cartes compactes restent lisibles sur petit écran', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 700);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: const TextScaler.linear(1.2)),
          child: child!,
        ),
        home: Scaffold(
          body: CustomScrollView(
            slivers: [
              TicketSliver(
                items: [demoTicket(status: TicketStatus.inProgress)],
                status: LoadStatus.loaded,
                empty: const SizedBox.shrink(),
                onRetry: () {},
                compact: true,
              ),
            ],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Lampe grillée'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  test('columnsForWidth suit les trois paliers', () {
    expect(columnsForWidth(360), 1);
    expect(columnsForWidth(800), 2);
    expect(columnsForWidth(1440), 3);
  });

  for (final entry in {
    'téléphone 360': const Size(360, 780),
    'tablette 800': const Size(800, 900),
    'ordinateur 1440': const Size(1440, 900),
  }.entries) {
    testWidgets('le contexte détecte $entry.key', (tester) async {
      tester.view.physicalSize = entry.value;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(body: Center(child: _ResponsiveProbe())),
        ),
      );

      final expected = switch (entry.value.width) {
        >= Breakpoints.desktop => 'false/false/true/3',
        >= Breakpoints.tablet => 'false/true/false/2',
        _ => 'true/false/false/1',
      };
      expect(find.text(expected), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  for (final entry in {
    'téléphone 360': const Size(360, 780),
    'tablette 800': const Size(800, 900),
    'ordinateur 1440': const Size(1440, 900),
  }.entries) {
    testWidgets('aucun débordement des blocs partagés sur $entry.key', (
      tester,
    ) async {
      tester.view.physicalSize = entry.value;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SafeArea(
              child: PageColumn(
                max: 1100,
                children: [
                  const TitleHeader('Écran de test'),
                  const KpiRow(
                    left: Kpi(
                      title: 'Signalements',
                      icon: 'bell',
                      caption: 'ce mois-ci',
                      count: 12,
                    ),
                    right: Kpi(
                      title: 'Clôturés',
                      icon: 'check',
                      caption: 'cette semaine',
                      count: 8,
                    ),
                  ),
                  const ResponsiveStats(
                    children: [
                      HeroStat(value: 4, label: 'À affecter'),
                      HeroStat(value: 2, label: 'Blocages'),
                      HeroStat(value: 6, label: 'En cours'),
                      HeroStat(value: 9, label: 'Clôturés'),
                    ],
                  ),
                  TicketColumn(
                    items: [
                      demoTicket(id: 't1', code: 'FX-1'),
                      demoTicket(id: 't2', code: 'FX-2'),
                      demoTicket(id: 't3', code: 'FX-3'),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  }
}
