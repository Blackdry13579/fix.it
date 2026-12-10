import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:fixit_app/core/error/failure.dart';
import 'package:fixit_app/core/result/result.dart';
import 'package:fixit_app/features/notifications/domain/entities/app_notification.dart';
import 'package:fixit_app/features/notifications/domain/repositories/notifications_repository.dart';
import 'package:fixit_app/features/notifications/domain/usecases/notifications_usecases.dart';
import 'package:fixit_app/features/notifications/presentation/bloc/notifications_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class NotificationsRepo extends Mock implements NotificationsRepository {}

void main() {
  late NotificationsRepo repo;
  late Completer<Result<void>> first;
  final a = AppNotification(
    id: 'a',
    icon: 'bell',
    text: 'A',
    createdAt: DateTime(2026),
    unread: true,
  );
  final b = AppNotification(
    id: 'b',
    icon: 'bell',
    text: 'B',
    createdAt: DateTime(2026),
    unread: true,
  );
  setUp(() {
    repo = NotificationsRepo();
    first = Completer<Result<void>>();
  });
  NotificationsBloc build() => NotificationsBloc(
    getNotifications: GetNotifications(repo),
    markRead: MarkNotificationRead(repo),
    markAllRead: MarkAllNotificationsRead(repo),
  );
  NotificationsState seed() =>
      NotificationsState(status: LoadStatus.loaded, items: [a, b]);

  blocTest<NotificationsBloc, NotificationsState>(
    'un échec remet la notification ouverte non lue et affiche une erreur',
    setUp: () => when(() => repo.markRead('a')).thenAnswer((_) => first.future),
    build: build,
    seed: seed,
    act: (bloc) async {
      bloc.add(const NotificationOpened('a'));
      await Future<void>.delayed(Duration.zero);
      expect(bloc.state.unreadCount, 1);
      first.complete(const Err(NetworkFailure()));
    },
    verify: (bloc) {
      expect(bloc.state.items, [a, b]);
      expect(bloc.state.notice?.text, isNotEmpty);
    },
  );

  blocTest<NotificationsBloc, NotificationsState>(
    'tout lire : un échec restaure seulement les notifications initialement non lues',
    setUp: () => when(() => repo.markAllRead()).thenAnswer((_) => first.future),
    build: build,
    seed: () => NotificationsState(
      status: LoadStatus.loaded,
      items: [a, b.copyWith(unread: false)],
    ),
    act: (bloc) async {
      bloc.add(const NotificationsAllRead());
      await Future<void>.delayed(Duration.zero);
      expect(bloc.state.unreadCount, 0);
      first.complete(const Err(NetworkFailure()));
    },
    verify: (bloc) {
      expect(bloc.state.items, [a, b.copyWith(unread: false)]);
      expect(bloc.state.notice, isNotNull);
    },
  );

  blocTest<NotificationsBloc, NotificationsState>(
    'deux opérations concurrentes sont traitées dans l’ordre sans annuler un succès',
    setUp: () {
      when(() => repo.markRead('a')).thenAnswer((_) => first.future);
      when(() => repo.markAllRead()).thenAnswer((_) async => const Ok(null));
    },
    build: build,
    seed: seed,
    act: (bloc) async {
      bloc.add(const NotificationOpened('a'));
      await Future<void>.delayed(Duration.zero);
      bloc.add(const NotificationsAllRead());
      await Future<void>.delayed(Duration.zero);
      first.complete(const Err(NetworkFailure()));
    },
    verify: (bloc) {
      expect(bloc.state.unreadCount, 0);
      verify(() => repo.markAllRead()).called(1);
    },
  );

  blocTest<NotificationsBloc, NotificationsState>(
    'une réponse tardive après déconnexion ne rétablit pas les anciennes notifications',
    setUp: () => when(() => repo.markRead('a')).thenAnswer((_) => first.future),
    build: build,
    seed: seed,
    act: (bloc) async {
      bloc.add(const NotificationOpened('a'));
      await Future<void>.delayed(Duration.zero);
      bloc.add(const NotificationsReset());
      await Future<void>.delayed(Duration.zero);
      first.complete(const Err(NetworkFailure()));
    },
    verify: (bloc) => expect(bloc.state, const NotificationsState()),
  );
}
