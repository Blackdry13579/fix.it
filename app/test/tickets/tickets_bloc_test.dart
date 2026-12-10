import 'dart:async';
import 'package:bloc_test/bloc_test.dart';
import 'package:fixit_app/core/error/failure.dart';
import 'package:fixit_app/core/result/result.dart';
import 'package:fixit_app/features/notifications/presentation/bloc/notifications_bloc.dart'
    show LoadStatus;
import 'package:fixit_app/features/tickets/domain/entities/ticket.dart';
import 'package:fixit_app/features/tickets/domain/usecases/tickets_usecases.dart';
import 'package:fixit_app/features/tickets/presentation/bloc/tickets_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../helpers/fixtures.dart';

class MockGetTickets extends Mock implements GetTickets {}

void main() {
  late MockGetTickets getTickets;
  late Completer<Result<List<Ticket>>> oldResponse;
  final t1 = demoTicket();
  final t2 = demoTicket(id: 't2', code: 'FX-2', status: TicketStatus.closed);

  setUp(() {
    getTickets = MockGetTickets();
    oldResponse = Completer<Result<List<Ticket>>>();
  });

  group('TicketsBloc', () {
    blocTest<TicketsBloc, TicketsState>(
      'la réponse tardive du compte précédent ne remplace pas le nouveau compte',
      setUp: () {
        when(() => getTickets()).thenAnswer((_) => oldResponse.future);
      },
      build: () => TicketsBloc(getTickets),
      act: (bloc) async {
        bloc.add(const TicketsRequested(userId: 'ancien'));
        await Future<void>.delayed(Duration.zero);
        when(() => getTickets()).thenAnswer((_) async => Ok([t2]));
        bloc.add(const TicketsRequested(userId: 'nouveau'));
        await Future<void>.delayed(Duration.zero);
        oldResponse.complete(Ok([t1]));
      },
      verify: (bloc) => expect(bloc.state.items, [t2]),
    );
    blocTest<TicketsBloc, TicketsState>(
      'recherche : seule la dernière saisie rapide est appliquée',
      build: () => TicketsBloc(getTickets),
      act: (bloc) => bloc
        ..add(const TicketsSearchChanged('l'))
        ..add(const TicketsSearchChanged('la'))
        ..add(const TicketsSearchChanged('lampe')),
      wait: const Duration(milliseconds: 400),
      expect: () => [const TicketsState(query: 'lampe')],
    );
    blocTest<TicketsBloc, TicketsState>(
      'chargement réussi : loading puis loaded',
      setUp: () =>
          when(() => getTickets()).thenAnswer((_) async => Ok([t1, t2])),
      build: () => TicketsBloc(getTickets),
      act: (b) => b.add(const TicketsRequested()),
      expect: () => [
        const TicketsState(status: LoadStatus.loading),
        TicketsState(status: LoadStatus.loaded, items: [t1, t2]),
      ],
    );

    blocTest<TicketsBloc, TicketsState>(
      'échec réseau : failure',
      setUp: () => when(
        () => getTickets(),
      ).thenAnswer((_) async => const Err(NetworkFailure())),
      build: () => TicketsBloc(getTickets),
      act: (b) => b.add(const TicketsRequested()),
      expect: () => [
        const TicketsState(status: LoadStatus.loading),
        const TicketsState(
          status: LoadStatus.failure,
          failure: NetworkFailure(),
        ),
      ],
    );

    blocTest<TicketsBloc, TicketsState>(
      'rechargement : la liste reste affichée pendant le chargement',
      setUp: () => when(() => getTickets()).thenAnswer((_) async => Ok([t1])),
      build: () => TicketsBloc(getTickets),
      seed: () => TicketsState(status: LoadStatus.loaded, items: [t1, t2]),
      act: (b) => b.add(const TicketsRequested()),
      expect: () => [
        TicketsState(status: LoadStatus.loaded, items: [t1]),
      ],
    );

    blocTest<TicketsBloc, TicketsState>(
      'TicketsReset : retour à l’état vide',
      build: () => TicketsBloc(getTickets),
      seed: () => TicketsState(status: LoadStatus.loaded, items: [t1]),
      act: (b) => b.add(const TicketsReset()),
      expect: () => [const TicketsState()],
    );
  });

  group('filterTickets / newestFirst', () {
    test('filtre par statut', () {
      expect(filterTickets([t1, t2], status: TicketStatus.closed), [t2]);
    });

    test('filtre par texte (titre, lieu, code)', () {
      expect(filterTickets([t1, t2], query: 'fx-2'), [t2]);
      expect(filterTickets([t1, t2], query: 'bâtiment'), [t1, t2]);
      expect(filterTickets([t1, t2], query: 'introuvable'), isEmpty);
    });

    test('du plus récent au plus ancien', () {
      final old = demoTicket(id: 'old', code: 'FX-0');
      final fresh = Ticket(
        id: 'new',
        code: 'FX-9',
        title: 'x',
        description: '',
        categoryId: 'c',
        categoryName: 'c',
        categoryIcon: 'i',
        categoryArt: 'generic',
        otherCategory: '',
        placeId: 'p1',
        placeName: 'A',
        room: '',
        priority: Priority.low,
        status: TicketStatus.fresh,
        isPublic: true,
        isOwn: true,
        duplicateCount: 0,
        hasPosition: false,
        hasPhoto: false,
        createdAt: DateTime(2026, 11, 20),
      );
      expect(newestFirst([old, fresh]).first.id, 'new');
    });
  });
}
