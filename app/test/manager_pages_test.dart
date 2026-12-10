import 'package:bloc_test/bloc_test.dart';
import 'package:fixit_app/features/notifications/presentation/bloc/notifications_bloc.dart';
import 'package:fixit_app/features/profile/presentation/cubit/settings_cubit.dart';
import 'package:fixit_app/features/tickets/domain/entities/ticket.dart';
import 'package:fixit_app/features/tickets/presentation/bloc/tickets_bloc.dart';
import 'package:fixit_app/features/tickets/presentation/pages/manager_interventions_page.dart';
import 'package:fixit_app/features/tickets/presentation/pages/manager_pages.dart';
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
  Future<void> buildPage(WidgetTester tester, Widget page) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final tickets = _Tickets();
    final notifications = _Notifications();
    final settings = SettingsCubit();
    addTearDown(settings.close);
    when(() => tickets.state).thenReturn(
      TicketsState(
        status: LoadStatus.loaded,
        items: [
          demoTicket(id: 'new', code: 'FX-1'),
          demoTicket(id: 'active', code: 'FX-2', status: TicketStatus.assigned),
          demoTicket(id: 'closed', code: 'FX-3', status: TicketStatus.closed),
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
        child: MaterialApp(home: Scaffold(body: page)),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('signalements : onglets et panneau de filtres', (tester) async {
    await buildPage(tester, const ManagerTicketsPage());
    expect(find.text('FX-1'), findsOneWidget);
    await tester.tap(find.text('Historique'));
    await tester.pumpAndSettle();
    expect(find.text('FX-2'), findsOneWidget);
    expect(find.text('FX-3'), findsOneWidget);
    await tester.tap(find.byTooltip('Filtres'));
    await tester.pumpAndSettle();
    expect(find.text('Filtrer les signalements'), findsOneWidget);
    expect(find.text('Catégorie'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
  testWidgets('interventions : accès aux missions actives et clôturées', (
    tester,
  ) async {
    await buildPage(tester, const ManagerInterventionsPage());
    expect(find.text('FX-2'), findsOneWidget);
    await tester.tap(find.text('Clôturées'));
    await tester.pumpAndSettle();
    expect(find.text('FX-3'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
