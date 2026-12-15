import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:fixit_app/core/responsive/responsive.dart';
import 'package:fixit_app/core/widgets/fx_layout.dart';

class _ColumnsProbe extends StatelessWidget {
  const _ColumnsProbe();

  @override
  Widget build(BuildContext context) =>
      Text('${context.listColumns}', textDirection: TextDirection.ltr);
}

Future<void> _pumpAt(WidgetTester tester, double width, Widget child) async {
  tester.view.physicalSize = Size(width, 900);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: child,
        ),
      ),
    ),
  );
  await tester.pump();
}

void main() {
  group('colonnes des listes', () {
    for (final entry in {699.0: '1', 700.0: '2', 1440.0: '2'}.entries) {
      testWidgets('${entry.key.toInt()} px → ${entry.value} colonne(s)', (
        tester,
      ) async {
        await _pumpAt(tester, entry.key, const _ColumnsProbe());
        expect(find.text(entry.value), findsOneWidget);
      });
    }
  });

  group('SplitList', () {
    testWidgets('une colonne garde l’ordre et la largeur', (tester) async {
      await _pumpAt(
        tester,
        390,
        SplitList(
          columns: 1,
          itemCount: 3,
          itemBuilder: (i) =>
              SizedBox(key: ValueKey('tile-$i'), height: 40, child: Text('$i')),
        ),
      );
      final first = tester.getRect(find.byKey(const ValueKey('tile-0')));
      final second = tester.getRect(find.byKey(const ValueKey('tile-1')));
      expect(second.top, greaterThan(first.top));
      expect(second.left, first.left);
      expect(first.width, second.width);
    });

    testWidgets('deux colonnes se lisent ligne par ligne', (tester) async {
      await _pumpAt(
        tester,
        900,
        SplitList(
          itemCount: 4,
          itemBuilder: (i) => SizedBox(
            key: ValueKey('tile-$i'),
            height: 40.0 + i * 20,
            child: Text('$i'),
          ),
        ),
      );
      final zero = tester.getRect(find.byKey(const ValueKey('tile-0')));
      final one = tester.getRect(find.byKey(const ValueKey('tile-1')));
      final two = tester.getRect(find.byKey(const ValueKey('tile-2')));
      expect(one.top, zero.top);
      expect(one.left, greaterThan(zero.left));
      expect(one.width, closeTo(zero.width, 1));
      expect(two.top, greaterThan(zero.top));
      expect(two.left, zero.left);
      expect(tester.takeException(), isNull);
    });
  });
}
