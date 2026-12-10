import 'package:bloc_test/bloc_test.dart';
import 'package:fixit_app/features/notifications/presentation/bloc/notifications_bloc.dart';
import 'package:fixit_app/features/profile/presentation/cubit/settings_cubit.dart';
import 'package:fixit_app/features/tickets/domain/entities/ticket.dart';
import 'package:fixit_app/features/tickets/presentation/bloc/tickets_bloc.dart';
import 'package:fixit_app/features/tickets/presentation/pages/technician_pages.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'helpers/fixtures.dart';

class _Tickets extends MockBloc<TicketsEvent, TicketsState>
    implements TicketsBloc {}

class _Notifications extends MockBloc<NotificationsEvent, NotificationsState>
    implements NotificationsBloc {}

void main() {
  for (final width in [320.0, 360.0, 412.0]) {
    testWidgets('technicien : onglets, recherche et filtre à $width dp', (
      tester,
    ) async {
      tester.view.physicalSize = Size(width, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final tickets = _Tickets(), notifications = _Notifications();
      final settings = SettingsCubit();
      addTearDown(settings.close);
      when(() => tickets.state).thenReturn(
        TicketsState(
          status: LoadStatus.loaded,
          items: [
            demoTicket(id: 'a', code: 'FX-1', status: TicketStatus.assigned),
            demoTicket(
              id: 'b',
              code: 'FX-2',
              status: TicketStatus.inProgress,
              isBlocked: true,
            ),
            demoTicket(id: 'c', code: 'FX-3', status: TicketStatus.closed),
          ],
        ),
      );
      when(
        () => notifications.state,
      ).thenReturn(const NotificationsState(status: LoadStatus.loaded));
      await tester.pumpWidget(
        MultiBlocProvider(
          providers: [
            BlocProvider<TicketsBloc>.value(value: tickets),
            BlocProvider<NotificationsBloc>.value(value: notifications),
            BlocProvider<SettingsCubit>.value(value: settings),
          ],
          child: const MaterialApp(home: Scaffold(body: TechnicianJobsPage())),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('FX-1'), findsOneWidget);
      expect(find.text('FX-2'), findsNothing);
      await tester.tap(find.text('Bloquées'));
      await tester.pumpAndSettle();
      expect(find.text('FX-2'), findsOneWidget);
      expect(find.text('FX-1'), findsNothing);
      await tester.tap(find.text('Clôturées'));
      await tester.pumpAndSettle();
      expect(find.text('FX-3'), findsOneWidget);
      await tester.enterText(
        find.byType(TextField).first,
        'aucune correspondance',
      );
      await tester.pumpAndSettle();
      expect(find.text('Aucune intervention'), findsOneWidget);
      await tester.tap(find.byTooltip('Filtres'));
      await tester.pumpAndSettle();
      expect(find.text('Filtrer les interventions'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
  testWidgets('accueil technicien : recherche conserve la charge réelle', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final tickets = _Tickets(), notifications = _Notifications();
    final settings = SettingsCubit();
    addTearDown(settings.close);
    when(() => tickets.state).thenReturn(
      TicketsState(
        status: LoadStatus.loaded,
        items: [
          demoTicket(id: 'a', code: 'FX-1', status: TicketStatus.assigned),
        ],
      ),
    );
    when(
      () => notifications.state,
    ).thenReturn(const NotificationsState(status: LoadStatus.loaded));
    await tester.pumpWidget(
      MultiBlocProvider(
        providers: [
          BlocProvider<TicketsBloc>.value(value: tickets),
          BlocProvider<NotificationsBloc>.value(value: notifications),
          BlocProvider<SettingsCubit>.value(value: settings),
        ],
        child: const MaterialApp(home: Scaffold(body: TechnicianHomePage())),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('FX-1'), findsOneWidget);
    expect(find.text('1 / 3'), findsOneWidget);
    await tester.enterText(
      find.byType(TextField).first,
      'aucune correspondance',
    );
    await tester.pumpAndSettle();
    expect(find.text('FX-1'), findsNothing);
    expect(find.text('1 / 3'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
