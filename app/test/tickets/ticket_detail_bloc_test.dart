import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:fixit_app/core/error/failure.dart';
import 'package:fixit_app/core/result/result.dart';
import 'package:fixit_app/features/tickets/domain/entities/ticket.dart';
import 'package:fixit_app/features/tickets/domain/repositories/tickets_repository.dart';
import 'package:fixit_app/features/tickets/domain/usecases/tickets_usecases.dart';
import 'package:fixit_app/features/tickets/presentation/bloc/ticket_detail_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../helpers/fixtures.dart';

class MockTicketsRepository extends Mock implements TicketsRepository {}

void main() {
  late MockTicketsRepository repository;
  late Completer<Result<Ticket>> response;
  late Completer<Result<Ticket>> refresh;
  final original = demoTicket();

  setUp(() {
    repository = MockTicketsRepository();
    response = Completer<Result<Ticket>>();
    when(() => repository.plusOne('t1')).thenAnswer((_) => response.future);
  });

  TicketDetailBloc build() => TicketDetailBloc(
    ticketId: 't1',
    getTicket: GetTicket(repository),
    addComment: AddComment(repository),
    addPlusOne: AddPlusOne(repository),
    assignTicket: AssignTicket(repository),
    startTicket: StartTicket(repository),
    closeTicket: CloseTicket(repository),
    blockTicket: BlockTicket(repository),
    unblockTicket: UnblockTicket(repository),
    addBlockMessage: AddBlockMessage(repository),
  );

  final optimistic = isA<TicketDetailState>()
      .having((s) => s.ticket?.duplicateCount, 'compteur anticipé', 1)
      .having((s) => s.busy, 'requête en cours', true)
      .having((s) => s.optimistic, 'optimiste', true);

  blocTest<TicketDetailBloc, TicketDetailState>(
    'confirmation : affiche immédiatement puis conserve la réponse serveur',
    build: build,
    seed: () =>
        TicketDetailState(status: DetailStatus.loaded, ticket: original),
    act: (bloc) async {
      bloc.add(const TicketPlusOned());
      await Future<void>.delayed(Duration.zero);
      expect(bloc.state.ticket?.duplicateCount, 1);
      expect(bloc.state.optimistic, isTrue);
      response.complete(Ok(original.copyWith(duplicateCount: 4)));
    },
    expect: () => [
      optimistic,
      isA<TicketDetailState>()
          .having((s) => s.ticket?.duplicateCount, 'compteur serveur', 4)
          .having((s) => s.busy, 'requête terminée', false)
          .having((s) => s.optimistic, 'optimiste', false)
          .having((s) => s.done, 'action', DetailAction.plusOned),
    ],
  );

  blocTest<TicketDetailBloc, TicketDetailState>(
    'échec réseau : restaure le compteur initial et affiche un message',
    build: build,
    seed: () =>
        TicketDetailState(status: DetailStatus.loaded, ticket: original),
    act: (bloc) async {
      bloc.add(const TicketPlusOned());
      await Future<void>.delayed(Duration.zero);
      response.complete(const Err(NetworkFailure()));
    },
    expect: () => [
      optimistic,
      isA<TicketDetailState>()
          .having((s) => s.ticket, 'ticket restauré', original)
          .having((s) => s.busy, 'requête terminée', false)
          .having((s) => s.optimistic, 'optimiste', false)
          .having((s) => s.notice, 'message', isNotNull),
    ],
  );

  blocTest<TicketDetailBloc, TicketDetailState>(
    'plusieurs pressions pendant la requête ne créent qu’une confirmation',
    build: build,
    seed: () =>
        TicketDetailState(status: DetailStatus.loaded, ticket: original),
    act: (bloc) async {
      bloc.add(const TicketPlusOned());
      await Future<void>.delayed(Duration.zero);
      bloc.add(const TicketPlusOned());
      await Future<void>.delayed(Duration.zero);
      response.complete(Ok(original.copyWith(duplicateCount: 1)));
    },
    expect: () => [
      optimistic,
      isA<TicketDetailState>().having(
        (s) => s.done,
        'action',
        DetailAction.plusOned,
      ),
    ],
    verify: (_) => verify(() => repository.plusOne('t1')).called(1),
  );

  blocTest<TicketDetailBloc, TicketDetailState>(
    'un ancien rafraîchissement ne remplace pas la réponse de confirmation',
    setUp: () {
      final oldRefresh = Completer<Result<Ticket>>();
      when(() => repository.get('t1')).thenAnswer((_) => oldRefresh.future);
      // Conservé dans le dépôt factice pour être résolu après la confirmation.
      refresh = oldRefresh;
    },
    build: build,
    seed: () =>
        TicketDetailState(status: DetailStatus.loaded, ticket: original),
    act: (bloc) async {
      bloc.add(const TicketDetailRequested());
      await Future<void>.delayed(Duration.zero);
      bloc.add(const TicketPlusOned());
      await Future<void>.delayed(Duration.zero);
      response.complete(Ok(original.copyWith(duplicateCount: 1)));
      await Future<void>.delayed(Duration.zero);
      refresh.complete(Ok(original));
    },
    expect: () => [
      optimistic,
      isA<TicketDetailState>().having(
        (s) => s.ticket?.duplicateCount,
        'confirmation conservée',
        1,
      ),
    ],
  );
}
