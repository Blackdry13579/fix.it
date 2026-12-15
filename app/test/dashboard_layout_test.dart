import 'package:bloc_test/bloc_test.dart';
import 'package:fixit_app/core/di/injection.dart';
import 'package:fixit_app/core/result/result.dart';
import 'package:fixit_app/core/shell/management_frame.dart';
import 'package:fixit_app/features/admin/domain/admin_repository.dart';
import 'package:fixit_app/features/admin/presentation/admin_users_page.dart';
import 'package:fixit_app/features/auth/domain/entities/app_user.dart';
import 'package:fixit_app/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:fixit_app/features/notifications/presentation/bloc/notifications_bloc.dart';
import 'package:fixit_app/features/places/domain/entities/place.dart';
import 'package:fixit_app/features/places/presentation/bloc/places_bloc.dart';
import 'package:fixit_app/features/places/presentation/pages/place_detail_page.dart';
import 'package:fixit_app/features/places/presentation/pages/places_page.dart';
import 'package:fixit_app/features/profile/presentation/cubit/settings_cubit.dart';
import 'package:fixit_app/features/stats/domain/entities/stats_data.dart';
import 'package:fixit_app/features/stats/domain/repositories/stats_repository.dart';
import 'package:fixit_app/features/stats/domain/usecases/get_stats.dart';
import 'package:fixit_app/features/stats/presentation/bloc/stats_bloc.dart';
import 'package:fixit_app/features/stats/presentation/pages/stats_page.dart';
import 'package:fixit_app/features/technicians/presentation/bloc/technicians_bloc.dart';
import 'package:fixit_app/features/tickets/domain/entities/ticket.dart';
import 'package:fixit_app/features/tickets/presentation/bloc/tickets_bloc.dart';
import 'package:fixit_app/features/tickets/presentation/pages/manager_dashboard_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';

import 'helpers/fixtures.dart';

class _Auth extends MockBloc<AuthEvent, AuthState> implements AuthBloc {}

class _Tickets extends MockBloc<TicketsEvent, TicketsState>
    implements TicketsBloc {}

class _Notifications extends MockBloc<NotificationsEvent, NotificationsState>
    implements NotificationsBloc {}

class _Technicians extends MockBloc<TechniciansEvent, TechniciansState>
    implements TechniciansBloc {}

class _Places extends MockBloc<PlacesEvent, PlacesState>
    implements PlacesBloc {}

class _StatsRepo implements StatsRepository {
  @override
  Future<Result<StatsData>> load({required int days}) async => const Ok(_data);
  @override
  Future<Result<StatsData>> loadPeriod({
    DateTime? start,
    DateTime? end,
  }) async => const Ok(_data);
}

const _data = StatsData(
  days: 30,
  total: 12,
  resolutionRate: 50,
  averageResolutionHours: 4.2,
  byPlace: {'Bloc A': 7, 'Bloc B': 5},
  byCategory: {'Électricité': 8, 'Plomberie': 4},
  statusCounts: {'fresh': 4, 'active': 2, 'closed': 6, 'blocked': 1},
);

class _AdminRepo implements AdminRepository {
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
  }) async => const Ok(null);
  @override
  Future<Result<void>> provision({
    required String name,
    required String email,
    required String password,
    required UserRole role,
  }) async => const Ok(null);
  @override
  Future<Result<void>> deactivate(String id) async => const Ok(null);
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

const _places = [
  Place(
    id: 'p1',
    name: 'Bloc A',
    kind: 'Bâtiment',
    rooms: [Room(id: 'r1', name: 'Salle 101', kind: 'Salle de cours')],
  ),
  Place(
    id: 'p2',
    name: 'Bloc B',
    kind: 'Bâtiment',
    rooms: [Room(id: 'r2', name: 'Labo 2', kind: 'Laboratoire')],
  ),
];

Future<void> _size(WidgetTester tester, double width) async {
  tester.view.physicalSize = Size(width, 1000);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

void _stubCommon(_Auth auth, _Notifications notifications) {
  const user = AppUser(
    id: 'm',
    name: 'Responsable',
    email: 'manager@example.test',
    role: UserRole.manager,
  );
  when(() => auth.state).thenReturn(const AuthLoggedIn(user: user));
  when(
    () => notifications.state,
  ).thenReturn(const NotificationsState(status: LoadStatus.loaded));
}

void main() {
  setUpAll(() => registerFallbackValue(const TechniciansRequested()));

  group('accueil responsable', () {
    Future<void> pumpHome(WidgetTester tester, double width) async {
      await _size(tester, width);
      final auth = _Auth();
      final tickets = _Tickets();
      final notifications = _Notifications();
      final technicians = _Technicians();
      _stubCommon(auth, notifications);
      when(() => tickets.state).thenReturn(
        TicketsState(
          status: LoadStatus.loaded,
          items: [
            demoTicket(),
            demoTicket(id: 't2', code: 'FX-2', status: TicketStatus.assigned),
            demoTicket(id: 't3', code: 'FX-3', status: TicketStatus.closed),
            demoTicket(
              id: 't4',
              code: 'FX-4',
              status: TicketStatus.inProgress,
              isBlocked: true,
            ),
          ],
        ),
      );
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
    }

    testWidgets('ordinateur : 4 KPI puis grille 7/5', (tester) async {
      await pumpHome(tester, 1440);
      expect(find.byKey(const ValueKey('manager-kpi-row')), findsOneWidget);
      expect(
        find.byKey(const ValueKey('manager-dashboard-grid')),
        findsOneWidget,
      );
      final kpi = tester.getSize(find.byKey(const ValueKey('manager-kpi-row')));
      expect(kpi.width, greaterThan(1000));
      // Blocages à gauche (7/12), nouveaux signalements à droite (5/12).
      final blocked = tester.getTopLeft(find.text('Blocages à traiter'));
      final fresh = tester.getTopLeft(find.text('Nouveaux signalements'));
      expect(fresh.dx, greaterThan(blocked.dx + 400));
      expect(tester.takeException(), isNull);
    });

    testWidgets('téléphone : ni KPI ni grille', (tester) async {
      await pumpHome(tester, 390);
      expect(find.byKey(const ValueKey('manager-kpi-row')), findsNothing);
      expect(
        find.byKey(const ValueKey('manager-dashboard-grid')),
        findsNothing,
      );
      expect(find.text('Vue d’ensemble'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  group('statistiques', () {
    Future<void> pumpStats(WidgetTester tester, double width) async {
      await _size(tester, width);
      final stats = StatsBloc(GetStats(_StatsRepo()));
      final notifications = _Notifications();
      final settings = SettingsCubit();
      addTearDown(stats.close);
      addTearDown(settings.close);
      when(
        () => notifications.state,
      ).thenReturn(const NotificationsState(status: LoadStatus.loaded));
      final router = GoRouter(
        routes: [GoRoute(path: '/', builder: (_, __) => const StatsPage())],
      );
      addTearDown(router.dispose);
      await tester.pumpWidget(
        MultiBlocProvider(
          providers: [
            BlocProvider<StatsBloc>.value(value: stats),
            BlocProvider<NotificationsBloc>.value(value: notifications),
            BlocProvider<SettingsCubit>.value(value: settings),
          ],
          child: MaterialApp.router(routerConfig: router),
        ),
      );
      await tester.pumpAndSettle();
    }

    testWidgets('ordinateur : onglets réduits, KPI et graphiques côte à côte', (
      tester,
    ) async {
      await pumpStats(tester, 1440);
      expect(find.text('Synthèse'), findsOneWidget);
      expect(find.text('Équipe'), findsOneWidget);
      expect(find.text('Vue globale'), findsNothing);
      expect(find.byKey(const ValueKey('stats-kpi-row')), findsOneWidget);
      expect(find.byKey(const ValueKey('stats-charts-row')), findsOneWidget);
      final places = tester.getTopLeft(find.text('Pannes par bâtiment'));
      final categories = tester.getTopLeft(find.text('Par catégorie'));
      expect(categories.dx, greaterThan(places.dx + 300));
      expect((places.dy - categories.dy).abs(), lessThan(80));
      expect(tester.takeException(), isNull);
    });

    testWidgets('tablette : 4 onglets et graphiques côte à côte', (
      tester,
    ) async {
      await pumpStats(tester, 768);
      expect(find.text('Vue globale'), findsOneWidget);
      expect(find.byKey(const ValueKey('stats-kpi-row')), findsNothing);
      expect(find.byKey(const ValueKey('stats-charts-row')), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('téléphone : graphiques empilés', (tester) async {
      await pumpStats(tester, 390);
      expect(find.byKey(const ValueKey('stats-charts-row')), findsNothing);
      expect(find.text('Pannes par bâtiment'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  group('utilisateurs admin', () {
    Future<void> pumpUsers(WidgetTester tester, double width) async {
      await _size(tester, width);
      final repo = _AdminRepo();
      sl.registerSingleton<AdminRepository>(repo);
      addTearDown(() => sl.unregister<AdminRepository>());
      final auth = _Auth();
      final notifications = _Notifications();
      final tech = _Technicians();
      _stubCommon(auth, notifications);
      when(() => tech.state).thenReturn(const TechniciansState());
      when(() => tech.add(any())).thenReturn(null);
      final settings = SettingsCubit();
      addTearDown(settings.close);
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
    }

    testWidgets('ordinateur : en-tête de tableau et ligne alignée', (
      tester,
    ) async {
      await pumpUsers(tester, 1440);
      expect(
        find.byKey(const ValueKey('admin-users-table-header')),
        findsOneWidget,
      );
      final name = tester.getTopLeft(find.text('Manager Test'));
      final email = tester.getTopLeft(find.text('manager@example.test'));
      expect((name.dy - email.dy).abs(), lessThan(2));
      expect(email.dx, greaterThan(name.dx + 150));
      expect(tester.takeException(), isNull);
    });

    testWidgets('téléphone : cartes, pas de tableau', (tester) async {
      await pumpUsers(tester, 390);
      expect(
        find.byKey(const ValueKey('admin-users-table-header')),
        findsNothing,
      );
      expect(find.text('Manager Test'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  group('lieux', () {
    Future<void> pumpPlaces(WidgetTester tester, double width) async {
      await _size(tester, width);
      final places = _Places();
      when(() => places.state).thenReturn(
        const PlacesState(status: LoadStatus.loaded, items: _places),
      );
      final notifications = _Notifications();
      when(
        () => notifications.state,
      ).thenReturn(const NotificationsState(status: LoadStatus.loaded));
      final settings = SettingsCubit();
      addTearDown(settings.close);
      await tester.pumpWidget(
        MultiBlocProvider(
          providers: [
            BlocProvider<PlacesBloc>.value(value: places),
            BlocProvider<NotificationsBloc>.value(value: notifications),
            BlocProvider<SettingsCubit>.value(value: settings),
          ],
          child: const MaterialApp(home: PlacesPage()),
        ),
      );
      await tester.pump();
    }

    testWidgets('ordinateur : maître-détail, sélection au clic', (
      tester,
    ) async {
      await pumpPlaces(tester, 1440);
      expect(
        find.byKey(const ValueKey('places-master-detail')),
        findsOneWidget,
      );
      expect(find.byKey(const ValueKey('places-detail-pane')), findsOneWidget);
      // Le premier lieu est sélectionné par défaut.
      expect(find.text('Salle 101'), findsOneWidget);
      await tester.tap(find.text('Bloc B').first);
      await tester.pump();
      expect(find.text('Labo 2'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('téléphone : liste simple, pas de maître-détail', (
      tester,
    ) async {
      await pumpPlaces(tester, 390);
      expect(find.byKey(const ValueKey('places-master-detail')), findsNothing);
      expect(find.text('Bloc A'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('détail d’un lieu sur ordinateur : 2 colonnes sur 900', (
      tester,
    ) async {
      await _size(tester, 1440);
      final places = _Places();
      when(() => places.state).thenReturn(
        const PlacesState(status: LoadStatus.loaded, items: _places),
      );
      final notifications = _Notifications();
      when(
        () => notifications.state,
      ).thenReturn(const NotificationsState(status: LoadStatus.loaded));
      final settings = SettingsCubit();
      addTearDown(settings.close);
      await tester.pumpWidget(
        MultiBlocProvider(
          providers: [
            BlocProvider<PlacesBloc>.value(value: places),
            BlocProvider<NotificationsBloc>.value(value: notifications),
            BlocProvider<SettingsCubit>.value(value: settings),
          ],
          child: const MaterialApp(home: PlaceDetailPage(id: 'p1')),
        ),
      );
      await tester.pump();
      expect(
        find.byKey(const ValueKey('place-detail-desktop')),
        findsOneWidget,
      );
      final panel = tester.getSize(
        find.byKey(const ValueKey('place-detail-desktop')),
      );
      expect(panel.width, lessThanOrEqualTo(900));
      // Les actions sont à droite des salles.
      final room = tester.getTopLeft(find.text('Salle 101'));
      final add = tester.getTopLeft(find.text('Ajouter une salle'));
      expect(add.dx, greaterThan(room.dx + 300));
      expect(tester.takeException(), isNull);
    });
  });
}
