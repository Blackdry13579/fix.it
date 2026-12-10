import 'package:bloc_test/bloc_test.dart';
import 'package:fixit_app/features/auth/domain/entities/app_user.dart';
import 'package:fixit_app/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:fixit_app/features/notifications/presentation/bloc/notifications_bloc.dart';
import 'package:fixit_app/features/profile/presentation/cubit/settings_cubit.dart';
import 'package:fixit_app/features/technicians/presentation/bloc/technicians_bloc.dart';
import 'package:fixit_app/features/tickets/domain/entities/ticket.dart';
import 'package:fixit_app/features/tickets/presentation/bloc/tickets_bloc.dart';
import 'package:fixit_app/features/tickets/presentation/pages/manager_dashboard_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import 'helpers/fixtures.dart';

class _Auth extends MockBloc<AuthEvent, AuthState> implements AuthBloc {}

class _Tickets extends MockBloc<TicketsEvent, TicketsState>
    implements TicketsBloc {}

class _Notifications extends MockBloc<NotificationsEvent, NotificationsState>
    implements NotificationsBloc {}

class _Technicians extends MockBloc<TechniciansEvent, TechniciansState>
    implements TechniciansBloc {}

void main() {
  for (final width in [320.0, 412.0]) {
    testWidgets('dashboard manager lisible à $width pixels', (tester) async {
      tester.view.physicalSize = Size(width, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final auth = _Auth();
      final tickets = _Tickets();
      final notifications = _Notifications();
      final technicians = _Technicians();
      const user = AppUser(
        id: 'm',
        name: 'Responsable',
        email: 'manager@example.test',
        role: UserRole.manager,
      );
      when(() => auth.state).thenReturn(const AuthLoggedIn(user: user));
      when(() => tickets.state).thenReturn(
        TicketsState(
          status: LoadStatus.loaded,
          items: [
            demoTicket(),
            demoTicket(id: 't2', code: 'FX-2', status: TicketStatus.assigned),
            demoTicket(id: 't3', code: 'FX-3', status: TicketStatus.closed),
          ],
        ),
      );
      when(
        () => notifications.state,
      ).thenReturn(const NotificationsState(status: LoadStatus.loaded));
      when(
        () => technicians.state,
      ).thenReturn(const TechniciansState(status: LoadStatus.loaded));
      final settings = SettingsCubit();
      addTearDown(settings.close);
      await tester.pumpWidget(
        MultiBlocProvider(
          providers: [
            BlocProvider<AuthBloc>.value(value: auth),
            BlocProvider<TicketsBloc>.value(value: tickets),
            BlocProvider<NotificationsBloc>.value(value: notifications),
            BlocProvider<TechniciansBloc>.value(value: technicians),
            BlocProvider<SettingsCubit>.value(value: settings),
          ],
          child: const MaterialApp(home: Scaffold(body: ManagerHomePage())),
        ),
      );
      await tester.pump();
      expect(find.text('Vue d’ensemble'), findsOneWidget);
      expect(find.text('3'), findsOneWidget);
      expect(find.text('Blocages à traiter'), findsNothing);
      expect(find.text('FX-1'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
