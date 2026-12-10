import 'package:bloc_test/bloc_test.dart';
import 'package:fixit_app/core/shell/management_frame.dart';
import 'package:fixit_app/core/shell/manager_navigation_bar.dart';
import 'package:fixit_app/features/auth/domain/entities/app_user.dart';
import 'package:fixit_app/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:fixit_app/features/notifications/presentation/bloc/notifications_bloc.dart';
import 'package:fixit_app/features/profile/presentation/cubit/settings_cubit.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';

class _Auth extends MockBloc<AuthEvent, AuthState> implements AuthBloc {}

class _Notifications extends MockBloc<NotificationsEvent, NotificationsState>
    implements NotificationsBloc {}

void main() {
  testWidgets(
    'page secondaire : menu et navigation manager restent accessibles',
    (tester) async {
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final auth = _Auth();
      final notifications = _Notifications();
      final settings = SettingsCubit();
      addTearDown(settings.close);
      const user = AppUser(
        id: 'm',
        name: 'Manager',
        email: 'manager@example.test',
        role: UserRole.manager,
      );
      when(() => auth.state).thenReturn(const AuthLoggedIn(user: user));
      when(
        () => notifications.state,
      ).thenReturn(const NotificationsState(status: LoadStatus.loaded));
      final router = GoRouter(
        routes: [
          GoRoute(
            path: '/',
            builder: (_, __) => const ManagementFrame(
              child: Scaffold(
                body: SafeArea(child: ManagementTopBar(title: 'Techniciens')),
              ),
            ),
          ),
          GoRoute(
            path: '/categories',
            builder: (_, __) => const Scaffold(body: Text('Page catégories')),
          ),
        ],
      );
      addTearDown(router.dispose);
      await tester.pumpWidget(
        MultiBlocProvider(
          providers: [
            BlocProvider<AuthBloc>.value(value: auth),
            BlocProvider<NotificationsBloc>.value(value: notifications),
            BlocProvider<SettingsCubit>.value(value: settings),
          ],
          child: MaterialApp.router(routerConfig: router),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(ManagerNavigationBar), findsOneWidget);
      await tester.tap(find.byTooltip('Menu'));
      await tester.pumpAndSettle();
      expect(find.text('Espace Manager'), findsOneWidget);
      expect(find.text('Gestion des rôles'), findsNothing);
      await tester.tap(find.text('Catégories de pannes'));
      await tester.pumpAndSettle();
      expect(find.text('Page catégories'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
