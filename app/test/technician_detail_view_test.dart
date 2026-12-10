import 'package:bloc_test/bloc_test.dart';
import 'package:fixit_app/features/auth/domain/entities/app_user.dart';
import 'package:fixit_app/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:fixit_app/features/tickets/domain/entities/ticket.dart';
import 'package:fixit_app/features/tickets/presentation/bloc/ticket_detail_bloc.dart';
import 'package:fixit_app/features/tickets/presentation/pages/ticket_detail_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'helpers/fixtures.dart';

class _Auth extends MockBloc<AuthEvent, AuthState> implements AuthBloc {}

class _Detail extends MockBloc<TicketDetailEvent, TicketDetailState>
    implements TicketDetailBloc {}

void main() {
  const user = AppUser(
    id: 'tech',
    name: 'Technicien',
    email: 'tech@example.test',
    role: UserRole.technician,
  );
  const tech = TechRef(
    id: 'tech',
    name: 'Technicien',
    specialties: [],
    activeCount: 1,
  );
  setUpAll(() => registerFallbackValue(const TicketStarted()));
  for (final status in [
    TicketStatus.assigned,
    TicketStatus.inProgress,
    TicketStatus.closed,
  ]) {
    testWidgets('fiche technicien : actions selon ${status.label}', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final auth = _Auth(), detail = _Detail();
      when(() => auth.state).thenReturn(const AuthLoggedIn(user: user));
      when(() => detail.state).thenReturn(
        TicketDetailState(
          status: DetailStatus.loaded,
          ticket: demoTicket(status: status, technician: tech),
        ),
      );
      when(() => detail.add(any())).thenReturn(null);
      await tester.pumpWidget(
        MultiBlocProvider(
          providers: [
            BlocProvider<AuthBloc>.value(value: auth),
            BlocProvider<TicketDetailBloc>.value(value: detail),
          ],
          child: const MaterialApp(home: TicketDetailPage()),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Détail de l’intervention'), findsOneWidget);
      if (status == TicketStatus.assigned) {
        expect(find.text('Commencer l’intervention'), findsOneWidget);
        await tester.tap(find.text('Commencer l’intervention'));
        verify(() => detail.add(const TicketStarted())).called(1);
      } else if (status == TicketStatus.inProgress) {
        expect(find.text('Blocage'), findsOneWidget);
        expect(find.text('Clôturer'), findsOneWidget);
      } else {
        expect(find.text('Commencer l’intervention'), findsNothing);
        expect(find.text('Clôturer'), findsNothing);
      }
      expect(tester.takeException(), isNull);
    });
  }
}
