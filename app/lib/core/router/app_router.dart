import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../features/admin/presentation/admin_users_page.dart';
import '../../features/auth/domain/entities/app_user.dart';
import '../../features/auth/presentation/bloc/auth_bloc.dart';
import '../../features/auth/presentation/pages/login_page.dart';
import '../../features/auth/presentation/pages/onboarding_page.dart';
import '../../features/auth/presentation/pages/register_page.dart';
import '../../features/auth/presentation/pages/splash_page.dart';
import '../../features/auth/presentation/pages/welcome_done_page.dart';
import '../../features/auth/presentation/pages/welcome_page.dart';
import '../../features/categories/presentation/pages/categories_page.dart';
import '../../features/notifications/presentation/pages/notifications_page.dart';
import '../../features/places/presentation/pages/place_detail_page.dart';
import '../../features/places/presentation/pages/places_page.dart';
import '../../features/profile/presentation/pages/profile_page.dart';
import '../../features/stats/presentation/bloc/stats_bloc.dart';
import '../../features/stats/presentation/pages/stats_page.dart';
import '../../features/technicians/presentation/pages/roles_page.dart';
import '../../features/technicians/presentation/pages/technician_detail_page.dart';
import '../../features/technicians/presentation/pages/technician_new_page.dart';
import '../../features/technicians/presentation/pages/technicians_page.dart';
import '../../features/tickets/presentation/bloc/report_bloc.dart';
import '../../features/tickets/presentation/bloc/ticket_detail_bloc.dart';
import '../../features/tickets/presentation/pages/manager_interventions_page.dart';
import '../../features/tickets/domain/entities/ticket.dart';
import '../../features/tickets/presentation/pages/manager_pages.dart';
import '../../features/tickets/presentation/pages/manager_dashboard_page.dart';
import '../../features/tickets/presentation/pages/report_page.dart';
import '../../features/tickets/presentation/pages/report_success_page.dart';
import '../../features/tickets/presentation/pages/reporter_alerts_page.dart';
import '../../features/tickets/presentation/pages/reporter_home_page.dart';
import '../../features/tickets/presentation/pages/technician_history_page.dart';
import '../../features/tickets/presentation/pages/technician_pages.dart';
import '../../features/tickets/presentation/pages/ticket_detail_page.dart';
import '../di/injection.dart';
import '../shell/app_shell.dart';
import '../shell/management_frame.dart';
import 'root_key.dart';

/// Pages visibles sans être connecté.
const _publicPaths = {
  '/splash',
  '/onboarding',
  '/welcome',
  '/login',
  '/register',
};

/// Ancienne route de l'onglet « Activité » du demandeur, conservée pour les liens déjà envoyés.
const _oldActivityPath = '/exchanges';
const _activityPath = '/my-reports';

/// Routes du responsable : fermées au demandeur et au technicien.
const _managerPaths = {
  '/stats',
  '/roles',
  '/technicians',
  '/places',
  '/categories',
  '/manager-interventions',
};

/// Onglet « Historique » du technicien : fermé au demandeur et au responsable.
const _technicianPaths = {'/history'};

/// Feuille de route « Nouveau signalement » : réservée au demandeur.
const _reportPath = '/report';

bool _isUnder(String location, String root) =>
    location == root || location.startsWith('$root/');

bool _isUnderAny(String location, Set<String> roots) =>
    roots.any((root) => _isUnder(location, root));

/// Le rôle vient de l'état auth (chargé par `/auth/me`), jamais du jeton.
bool _roleCanOpen(UserRole role, String location) => switch (role) {
  UserRole.reporter =>
    !_isUnderAny(location, _managerPaths) &&
        !_isUnderAny(location, _technicianPaths),
  UserRole.technician =>
    !_isUnderAny(location, _managerPaths) && !_isUnder(location, _reportPath),
  UserRole.manager =>
    !_isUnder(location, '/roles') &&
        !_isUnderAny(location, _technicianPaths) &&
        !_isUnder(location, _reportPath),
  UserRole.admin =>
    !_isUnderAny(location, _technicianPaths) &&
        !_isUnder(location, _reportPath),
};

/// Le routeur se met à jour quand l'état de connexion change.
class _AuthRefresh extends ChangeNotifier {
  _AuthRefresh(Stream<AuthState> stream) {
    _sub = stream.listen((_) => notifyListeners());
  }

  late final StreamSubscription<AuthState> _sub;

  @override
  void dispose() {
    _sub.cancel();
    super.dispose();
  }
}

/// Détermine où doit aller la personne selon qu'elle est connectée ou non. Renvoie null = rester.
String? authRedirect(AuthState auth, String location) {
  if (auth is AuthUnknown) return location == '/splash' ? null : '/splash';
  if (auth is AuthLoggedOut) {
    return _publicPaths.contains(location) ? null : '/welcome';
  }
  if (auth is AuthLoggedIn) {
    if (_isUnder(location, '/admin') && auth.user.role != UserRole.admin) {
      return '/home';
    }
    if (location == _oldActivityPath) return _activityPath;
    if (_publicPaths.contains(location)) {
      return auth.isNew ? '/welcome-done' : '/home';
    }
    if (location == '/welcome-done' && !auth.isNew) return '/home';
    if (!_roleCanOpen(auth.user.role, location)) return '/home';
  }
  return null;
}

GoRouter buildRouter(AuthBloc auth) {
  return GoRouter(
    navigatorKey: rootNavigatorKey,
    initialLocation: '/splash',
    refreshListenable: _AuthRefresh(auth.stream),
    redirect: (context, state) => authRedirect(auth.state, state.uri.path),
    routes: [
      GoRoute(path: '/splash', builder: (_, __) => const SplashPage()),
      GoRoute(path: '/onboarding', builder: (_, __) => const OnboardingPage()),
      GoRoute(path: '/welcome', builder: (_, __) => const WelcomePage()),
      GoRoute(path: '/login', builder: (_, __) => const LoginPage()),
      GoRoute(path: '/register', builder: (_, __) => const RegisterPage()),
      GoRoute(
        path: '/welcome-done',
        builder: (_, __) => const WelcomeDonePage(),
      ),

      // Onglets communs : le nombre et les libellés dépendent du rôle (voir AppShell).
      StatefulShellRoute.indexedStack(
        builder: (context, state, shell) =>
            AppShell(shell: shell, location: state.uri.path),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/home',
                builder: (context, _) => _byRole(
                  context,
                  reporter: const ReporterHomePage(),
                  technician: const TechnicianHomePage(),
                  manager: const ManagerHomePage(),
                  admin: const ManagerHomePage(),
                ),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: _activityPath,
                builder: (context, state) => _byRole(
                  context,
                  reporter: const ReporterAlertsPage(),
                  technician: const TechnicianJobsPage(),
                  manager: ManagerTicketsPage(
                    initialStatus: state.uri.queryParameters['status'] == 'new'
                        ? TicketStatus.fresh
                        : null,
                  ),
                  admin: ManagerTicketsPage(
                    initialStatus: state.uri.queryParameters['status'] == 'new'
                        ? TicketStatus.fresh
                        : null,
                  ),
                ),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/history',
                builder: (_, __) => const TechnicianHistoryPage(),
              ),
              GoRoute(
                path: '/manager-interventions',
                builder: (_, __) => const ManagerInterventionsPage(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/profile',
                builder: (_, __) => const SafeArea(child: ProfilePage()),
              ),
            ],
          ),
        ],
      ),

      GoRoute(
        path: '/report',
        parentNavigatorKey: rootNavigatorKey,
        builder: (_, __) => BlocProvider(
          create: (_) => sl<ReportBloc>(),
          child: const ReportPage(),
        ),
        routes: [
          GoRoute(
            path: 'success/:id',
            builder: (_, state) => ReportSuccessPage(
              ticketId: state.pathParameters['id']!,
              code: state.uri.queryParameters['code'] ?? '',
            ),
          ),
        ],
      ),
      GoRoute(
        path: '/ticket/:id',
        parentNavigatorKey: rootNavigatorKey,
        builder: (_, state) => BlocProvider(
          // La clé force un nouveau bloc quand on ouvre une autre panne.
          key: ValueKey(state.pathParameters['id']),
          create: (_) =>
              sl<TicketDetailBloc>(param1: state.pathParameters['id']!)
                ..add(const TicketDetailRequested()),
          child: const TicketDetailPage(),
        ),
      ),
      GoRoute(
        path: '/notifications',
        parentNavigatorKey: rootNavigatorKey,
        builder: (_, __) => const NotificationsPage(),
      ),

      GoRoute(
        path: '/admin/users',
        parentNavigatorKey: rootNavigatorKey,
        builder: (_, __) => const ManagementFrame(child: AdminUsersPage()),
      ),

      // Pages du responsable.
      GoRoute(
        path: '/technicians',
        parentNavigatorKey: rootNavigatorKey,
        builder: (_, __) => const ManagementFrame(child: TechniciansPage()),
        routes: [
          // « new » avant « :id », sinon « new » serait pris pour un identifiant.
          GoRoute(
            path: 'new',
            builder: (_, __) =>
                const ManagementFrame(child: TechnicianNewPage()),
          ),
          GoRoute(
            path: ':id',
            builder: (_, state) => ManagementFrame(
              child: TechnicianDetailPage(id: state.pathParameters['id']!),
            ),
          ),
        ],
      ),
      GoRoute(
        path: '/places',
        parentNavigatorKey: rootNavigatorKey,
        builder: (_, __) => const ManagementFrame(child: PlacesPage()),
        routes: [
          GoRoute(
            path: ':id',
            builder: (_, state) => ManagementFrame(
              child: PlaceDetailPage(id: state.pathParameters['id']!),
            ),
          ),
        ],
      ),
      GoRoute(
        path: '/categories',
        parentNavigatorKey: rootNavigatorKey,
        builder: (_, __) => const ManagementFrame(child: CategoriesPage()),
      ),
      GoRoute(
        path: '/stats',
        parentNavigatorKey: rootNavigatorKey,
        builder: (_, __) => BlocProvider(
          create: (_) => sl<StatsBloc>(),
          child: const ManagementFrame(child: StatsPage()),
        ),
      ),
      GoRoute(
        path: '/roles',
        parentNavigatorKey: rootNavigatorKey,
        // Encadré comme les autres pages de gestion : l'entrée « Rôles » de la
        // barre latérale doit garder la navigation. L'écran n'avait auparavant
        // aucune navigation, le téléphone gagne donc la barre du bas.
        builder: (_, __) => const ManagementFrame(child: RolesPage()),
      ),
    ],
  );
}

Widget _byRole(
  BuildContext context, {
  required Widget reporter,
  required Widget technician,
  required Widget manager,
  required Widget admin,
}) {
  final s = context.watch<AuthBloc>().state;
  if (s is! AuthLoggedIn) return const SizedBox.shrink();
  return switch (s.user.role) {
    UserRole.reporter => reporter,
    UserRole.technician => technician,
    UserRole.manager => manager,
    UserRole.admin => admin,
  };
}
