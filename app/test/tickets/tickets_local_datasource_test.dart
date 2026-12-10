import 'dart:async';
import 'package:fixit_app/features/tickets/data/datasources/tickets_local_datasource.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../helpers/fixtures.dart';

class MockPreferences extends Mock implements SharedPreferences {}

void main() {
  test(
    'les signalements en cache sont isolés par utilisateur et effacés à la déconnexion',
    () async {
      SharedPreferences.setMockInitialValues({'fixit.tickets.cache.v1': '[]'});
      final prefs = await SharedPreferences.getInstance();
      final cache = TicketsLocalDataSource(prefs);
      cache.startSession('responsable');
      await cache.write('responsable', [demoTicket(id: 'prive')]);
      cache.startSession('demandeur');
      await cache.write('demandeur', [demoTicket(id: 'public')]);
      expect(cache.read('demandeur').single.id, 'public');
      expect(cache.read('autre'), isEmpty);
      cache.startSession('responsable');
      expect(cache.read('responsable').single.id, 'prive');
      await cache.clear();
      expect(cache.read('responsable'), isEmpty);
      expect(cache.read('demandeur'), isEmpty);
      expect(prefs.getString('fixit.tickets.cache.v1'), isNull);
    },
  );

  test('déconnexion pendant une écriture : le cache reste effacé', () async {
    final prefs = MockPreferences();
    final saved = <String, String>{};
    final gate = Completer<void>();
    when(() => prefs.setString(any(), any())).thenAnswer((invocation) async {
      await gate.future;
      saved[invocation.positionalArguments[0] as String] =
          invocation.positionalArguments[1] as String;
      return true;
    });
    when(() => prefs.getKeys()).thenAnswer((_) => saved.keys.toSet());
    when(() => prefs.remove(any())).thenAnswer((invocation) async {
      saved.remove(invocation.positionalArguments[0] as String);
      return true;
    });
    final cache = TicketsLocalDataSource(prefs);
    cache.startSession('manager');
    final pending = cache.write('manager', [demoTicket(id: 'prive')]);
    await Future<void>.delayed(Duration.zero);
    final logout = cache.clear();
    await cache.write('manager', [demoTicket(id: 'retard')]);
    gate.complete();
    await pending;
    await logout;
    expect(saved, isEmpty);
    verify(() => prefs.setString(any(), any())).called(1);
  });

  test(
    'changement de compte pendant une écriture : aucune donnée de l’ancien compte dans le nouveau',
    () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final cache = TicketsLocalDataSource(prefs);
      cache.startSession('manager');
      final pending = cache.write('manager', [demoTicket(id: 'prive')]);
      cache.startSession('demandeur');
      await pending;
      await cache.write('demandeur', [demoTicket(id: 'public')]);
      expect(cache.read('demandeur').single.id, 'public');
      expect(cache.read('manager'), isEmpty);
      await cache.clear();
      cache.startSession('manager');
      expect(cache.read('manager'), isEmpty);
    },
  );
}
