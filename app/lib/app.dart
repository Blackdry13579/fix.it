import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import 'core/di/injection.dart';
import 'core/router/app_router.dart';
import 'core/bloc/notice.dart';
import 'core/theme/app_theme.dart';
import 'core/widgets/fx_overlays.dart';
import 'features/auth/domain/entities/app_user.dart';
import 'features/auth/presentation/bloc/auth_bloc.dart';
import 'features/categories/presentation/bloc/categories_bloc.dart';
import 'features/notifications/presentation/bloc/notifications_bloc.dart';
import 'features/places/presentation/bloc/places_bloc.dart';
import 'features/profile/presentation/cubit/settings_cubit.dart';
import 'features/technicians/presentation/bloc/technicians_bloc.dart';
import 'features/tickets/presentation/bloc/tickets_bloc.dart';

class FixItApp extends StatefulWidget {
  const FixItApp({super.key});

  @override
  State<FixItApp> createState() => _FixItAppState();
}

class _FixItAppState extends State<FixItApp> {
  late final AuthBloc _auth = sl<AuthBloc>()..add(const AuthStarted());
  late final GoRouter _router = buildRouter(_auth);

  @override
  void dispose() {
    _router.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider<AuthBloc>.value(value: _auth),
        BlocProvider<TicketsBloc>.value(value: sl<TicketsBloc>()),
        BlocProvider<NotificationsBloc>.value(value: sl<NotificationsBloc>()),
        BlocProvider<PlacesBloc>.value(value: sl<PlacesBloc>()),
        BlocProvider<CategoriesBloc>.value(value: sl<CategoriesBloc>()),
        BlocProvider<TechniciansBloc>.value(value: sl<TechniciansBloc>()),
        BlocProvider<SettingsCubit>.value(value: sl<SettingsCubit>()),
      ],
      child: MaterialApp.router(
        title: 'FixIt',
        debugShowCheckedModeBanner: false,
        theme: buildAppTheme(),
        routerConfig: _router,
        builder: (context, child) =>
            _RootListener(child: child ?? const SizedBox.shrink()),
      ),
    );
  }
}

/// Écoute la connexion pour charger (ou vider) les données, et affiche les messages de l'auth.
class _RootListener extends StatelessWidget {
  const _RootListener({required this.child});

  final Widget child;

  void _load(BuildContext context, AppUser user) {
    context.read<TicketsBloc>().add(
      TicketsRequested(userId: '${user.id}:${user.role.api}'),
    );
    context.read<NotificationsBloc>().add(const NotificationsRequested());
    context.read<PlacesBloc>().add(const PlacesRequested());
    context.read<CategoriesBloc>().add(const CategoriesRequested());
    if (user.role == UserRole.manager || user.role == UserRole.admin) {
      context.read<TechniciansBloc>().add(const TechniciansRequested());
    }
  }

  void _reset(BuildContext context) {
    context.read<TicketsBloc>().add(const TicketsReset());
    context.read<NotificationsBloc>().add(const NotificationsReset());
    context.read<PlacesBloc>().add(const PlacesReset());
    context.read<CategoriesBloc>().add(const CategoriesReset());
    context.read<TechniciansBloc>().add(const TechniciansReset());
  }

  @override
  Widget build(BuildContext context) {
    return MultiBlocListener(
      listeners: [
        // Données : chargées à la connexion, vidées à la déconnexion.
        BlocListener<AuthBloc, AuthState>(
          listenWhen: (a, b) {
            final before = a is AuthLoggedIn
                ? '${a.user.id}:${a.user.role.api}'
                : null;
            final after = b is AuthLoggedIn
                ? '${b.user.id}:${b.user.role.api}'
                : null;
            return before != after;
          },
          listener: (context, state) {
            if (state is AuthLoggedIn) {
              _load(context, state.user);
            } else if (state is AuthLoggedOut) {
              _reset(context);
            }
          },
        ),
        // Messages (« Bienvenue… », « Session expirée… »).
        BlocListener<AuthBloc, AuthState>(
          listenWhen: (a, b) =>
              _noticeOf(a)?.id != _noticeOf(b)?.id && _noticeOf(b) != null,
          listener: (context, state) => showToastRoot(_noticeOf(state)!.text),
        ),
      ],
      child: child,
    );
  }

  static Notice? _noticeOf(AuthState s) => switch (s) {
    AuthLoggedIn() => s.notice,
    AuthLoggedOut() => s.notice,
    _ => null,
  };
}
