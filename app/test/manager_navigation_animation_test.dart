import 'package:fixit_app/core/shell/manager_navigation_bar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('navigation animée sur un petit écran', (tester) async {
    tester.view.physicalSize = const Size(320, 700);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    var selected = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          bottomNavigationBar: StatefulBuilder(
            builder: (context, setState) => ManagerNavigationBar(
              selected: selected,
              labels: const [
                'Accueil',
                'Signalements',
                'Interventions',
                'Profil',
              ],
              onSelected: (value) => setState(() => selected = value),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.bySemanticsLabel('Signalements'));
    await tester.pump(const Duration(milliseconds: 160));
    await tester.pumpAndSettle();
    expect(selected, 1);
    expect(tester.takeException(), isNull);
  });
  testWidgets('navigation technicien à trois destinations', (tester) async {
    tester.view.physicalSize = const Size(320, 700);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    var selected = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          bottomNavigationBar: StatefulBuilder(
            builder: (context, setState) => ManagerNavigationBar(
              selected: selected,
              labels: const ['Accueil', 'Interventions', 'Profil'],
              icons: const [Icons.home, Icons.build, Icons.person],
              onSelected: (value) => setState(() => selected = value),
            ),
          ),
        ),
      ),
    );
    expect(find.bySemanticsLabel('Historique'), findsNothing);
    await tester.tap(find.bySemanticsLabel('Interventions'));
    await tester.pump(const Duration(milliseconds: 200));
    await tester.pumpAndSettle();
    expect(selected, 1);
    expect(tester.takeException(), isNull);
  });
}
