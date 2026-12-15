import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../features/auth/presentation/bloc/auth_bloc.dart';
import '../../features/notifications/presentation/widgets/notification_bell.dart';
import '../../features/profile/presentation/cubit/settings_cubit.dart';
import '../responsive/responsive.dart';
import '../theme/app_text.dart';
import '../icons/management_icons.dart';
import 'app_sidebar.dart';
import 'app_shell.dart';
import 'manager_navigation_bar.dart';
import 'responsive_scaffold.dart';

/// Cadre des pages secondaires de gestion : même barre latérale que le reste de
/// l'application à partir de 700 px, barre du bas et tiroir en dessous.
class ManagementFrame extends StatelessWidget {
  const ManagementFrame({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthBloc>().state;
    if (auth is! AuthLoggedIn || !auth.user.canManageTickets) {
      return child;
    }
    final t = context.watch<SettingsCubit>().state.t;
    final location = GoRouterState.of(context).uri.path;
    return _ManagementScope(
      openDrawer: () => showManagementDrawer(context, auth.user),
      child: ResponsiveScaffold(
        user: auth.user,
        location: location,
        tabs: roleTabs(auth.user.role, t),
        onSelectTab: (tab) => context.go(tab.route),
        body: child,
        mobileDrawer: ManagementDrawer(user: auth.user),
        mobileBottomBar: ValueListenableBuilder<int>(
          valueListenable: managementNavigationIndex,
          builder: (context, selected, _) => ManagerNavigationBar(
            selected: selected.clamp(0, 3),
            labels: [
              t('Accueil'),
              t('Signalements'),
              t('Interventions'),
              t('Profil'),
            ],
            onSelected: (index) async {
              managementNavigationIndex.value = index;
              await Future<void>.delayed(const Duration(milliseconds: 400));
              if (!context.mounted) return;
              context.go(
                [
                  '/home',
                  '/my-reports',
                  '/manager-interventions',
                  '/profile',
                ][index],
              );
            },
          ),
        ),
      ),
    );
  }
}

class _ManagementScope extends InheritedWidget {
  const _ManagementScope({required this.openDrawer, required super.child});
  final VoidCallback openDrawer;
  @override
  bool updateShouldNotify(covariant _ManagementScope oldWidget) => false;
}

class ManagementTopBar extends StatelessWidget {
  const ManagementTopBar({
    super.key,
    required this.title,
    this.yellowBack = false,
    this.compactBack = false,
  });
  final String title;
  final bool yellowBack;
  final bool compactBack;
  @override
  Widget build(BuildContext context) => Padding(
    // Comme les onglets principaux : 10 dp d'espace puis 8 dp d'en-tête.
    padding: const EdgeInsets.only(top: 18),
    child: Row(
      children: [
        if (yellowBack)
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: Material(
              color: const Color(0xFFF4D329),
              shape: const CircleBorder(),
              child: InkWell(
                customBorder: const CircleBorder(),
                onTap: () =>
                    context.canPop() ? context.pop() : context.go('/home'),
                child: const SizedBox(
                  width: 34,
                  height: 34,
                  child: Icon(LucideIcons.arrowLeft, size: 18),
                ),
              ),
            ),
          )
        else if (compactBack)
          SizedBox(
            width: 32,
            height: 48,
            child: IconButton(
              tooltip: 'Retour',
              padding: EdgeInsets.zero,
              alignment: Alignment.centerLeft,
              onPressed: () =>
                  context.canPop() ? context.pop() : context.go('/home'),
              icon: const Icon(LucideIcons.chevronLeft, size: 21),
            ),
          )
        else
          IconButton(
            tooltip: 'Retour',
            onPressed: () =>
                context.canPop() ? context.pop() : context.go('/home'),
            icon: const Icon(LucideIcons.chevronLeft, size: 21),
          ),
        Expanded(
          child: Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppText.display(
              17,
              weight: FontWeight.w700,
              color: const Color(0xFF666666),
            ),
          ),
        ),
        const NotificationBell(lucide: true),
        // Le menu burger disparaît avec la barre latérale.
        if (!context.isWide)
          IconButton(
            tooltip: 'Menu',
            onPressed: () => context
                .dependOnInheritedWidgetOfExactType<_ManagementScope>()
                ?.openDrawer(),
            icon: const FixitMenuIcon(size: 24),
          ),
      ],
    ),
  );
}
