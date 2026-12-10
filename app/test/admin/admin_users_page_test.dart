import 'package:bloc_test/bloc_test.dart';
import 'package:fixit_app/core/di/injection.dart';
import 'package:fixit_app/core/result/result.dart';
import 'package:fixit_app/core/shell/management_frame.dart';
import 'package:fixit_app/features/admin/domain/admin_repository.dart';
import 'package:fixit_app/features/admin/presentation/admin_users_page.dart';
import 'package:fixit_app/features/auth/domain/entities/app_user.dart';
import 'package:fixit_app/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:fixit_app/features/notifications/presentation/bloc/notifications_bloc.dart';
import 'package:fixit_app/features/profile/presentation/cubit/settings_cubit.dart';
import 'package:fixit_app/features/technicians/presentation/bloc/technicians_bloc.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';

class _Auth extends MockBloc<AuthEvent, AuthState> implements AuthBloc {}

class _Notifications extends MockBloc<NotificationsEvent, NotificationsState>
    implements NotificationsBloc {}

class _Tech extends MockBloc<TechniciansEvent, TechniciansState>
    implements TechniciansBloc {}

class _Repo implements AdminRepository {
  final users = <AppUser>[
    const AppUser(
      id: '1',
      name: 'Manager Test',
      email: 'manager@example.test',
      role: UserRole.manager,
    ),
    const AppUser(
      id: '2',
      name: 'Technicien Test',
      email: 'tech@example.test',
      role: UserRole.technician,
    ),
  ];
  @override
  Future<Result<List<AppUser>>> listUsers() async => Ok(List.of(users));
  @override
  Future<Result<void>> edit({
    required String id,
    required String name,
    required String email,
    String? newPassword,
  }) async {
    final i = users.indexWhere((u) => u.id == id);
    users[i] = AppUser(id: id, name: name, email: email, role: users[i].role);
    return const Ok(null);
  }

  @override
  Future<Result<void>> provision({
    required String name,
    required String email,
    required String password,
    required UserRole role,
  }) async {
    users.add(AppUser(id: '3', name: name, email: email, role: role));
    return const Ok(null);
  }

  @override
  Future<Result<void>> deactivate(String id) async {
    users.removeWhere((u) => u.id == id);
    return const Ok(null);
  }

  @override
  Future<Result<CreatedManager>> createManager({
    required String name,
    required String email,
  }) => throw UnimplementedError();
  @override
  Future<Result<void>> updateRole({
    required String userId,
    required UserRole role,
  }) => throw UnimplementedError();
}

void main() {
  setUpAll(() => registerFallbackValue(const TechniciansRequested()));
  for (final width in [320.0, 360.0, 412.0]) {
    testWidgets('page utilisateurs, filtre et feuilles à $width dp', (
      tester,
    ) async {
      tester.view.physicalSize = Size(width, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final repo = _Repo();
      sl.registerSingleton<AdminRepository>(repo);
      addTearDown(() => sl.unregister<AdminRepository>());
      final auth = _Auth(), notifications = _Notifications(), tech = _Tech();
      final settings = SettingsCubit();
      addTearDown(settings.close);
      when(() => auth.state).thenReturn(
        const AuthLoggedIn(
          user: AppUser(
            id: 'admin',
            name: 'Admin',
            email: 'admin@example.test',
            role: UserRole.admin,
          ),
        ),
      );
      when(
        () => notifications.state,
      ).thenReturn(const NotificationsState(status: LoadStatus.loaded));
      when(() => tech.state).thenReturn(const TechniciansState());
      when(() => tech.add(any())).thenReturn(null);
      final router = GoRouter(
        routes: [
          GoRoute(
            path: '/',
            builder: (_, __) => const ManagementFrame(child: AdminUsersPage()),
          ),
        ],
      );
      addTearDown(router.dispose);
      await tester.pumpWidget(
        MultiBlocProvider(
          providers: [
            BlocProvider<AuthBloc>.value(value: auth),
            BlocProvider<NotificationsBloc>.value(value: notifications),
            BlocProvider<TechniciansBloc>.value(value: tech),
            BlocProvider<SettingsCubit>.value(value: settings),
          ],
          child: MaterialApp.router(routerConfig: router),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Utilisateurs'), findsOneWidget);
      await tester.tap(find.byTooltip('Filtres'));
      await tester.pumpAndSettle();
      expect(
        tester.getTopLeft(find.text('Tous').last).dx,
        greaterThan(width / 2 - 60),
      );
      await tester.tap(find.text('Techniciens').last);
      await tester.pumpAndSettle();
      expect(find.text('Manager Test'), findsNothing);
      expect(find.text('Technicien Test'), findsOneWidget);
      await tester.tap(find.byTooltip('Modifier'));
      await tester.pumpAndSettle();
      expect(find.text('Nouveau mot de passe'), findsOneWidget);
      await tester.tap(find.text('Annuler'));
      await tester.pumpAndSettle();
      expect(find.text('Nouveau mot de passe'), findsNothing);
      await tester.tap(find.byType(FloatingActionButton));
      await tester.pumpAndSettle();
      expect(find.text('Ajouter un utilisateur'), findsOneWidget);
      expect(find.text('Responsable'), findsOneWidget);
      await tester.tap(find.text('Technicien').last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Annuler'));
      await tester.pumpAndSettle();
      expect(find.text('Ajouter un utilisateur'), findsNothing);
      if (width == 412.0) {
        await tester.tap(find.byTooltip('Filtres'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Tous').last);
        await tester.pumpAndSettle();
        await tester.tap(find.byTooltip('Modifier').first);
        await tester.pumpAndSettle();
        expect(find.text('Nouveau mot de passe'), findsOneWidget);
        await tester.tap(find.byTooltip('Modifier').last);
        await tester.pumpAndSettle();
        expect(find.text('Nouveau mot de passe'), findsOneWidget);
        final editable = find.byType(EditableText);
        await tester.enterText(editable.at(1), 'Technicien Modifié');
        await tester.tap(find.text('Enregistrer'));
        await tester.pumpAndSettle();
        expect(find.text('Technicien Modifié'), findsOneWidget);
        await tester.tap(find.byType(FloatingActionButton));
        await tester.pumpAndSettle();
        final inputs = find.descendant(
          of: find.byType(BottomSheet),
          matching: find.byType(EditableText),
        );
        await tester.enterText(inputs.at(0), 'Nouveau Manager');
        await tester.enterText(inputs.at(1), 'new@example.test');
        await tester.enterText(inputs.at(2), 'secret123');
        await tester.tap(find.text('Créer'));
        await tester.pumpAndSettle();
        expect(find.text('Nouveau Manager'), findsOneWidget);
      }
      expect(tester.takeException(), isNull);
    });
  }
}
