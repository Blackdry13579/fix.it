import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../features/auth/domain/entities/app_user.dart';
import '../../features/auth/presentation/bloc/auth_bloc.dart';
import '../../features/profile/presentation/cubit/settings_cubit.dart';
import '../icons/app_icon.dart';
import '../theme/app_colors.dart';
import '../theme/app_text.dart';
import '../widgets/fx_overlays.dart';
import 'app_sidebar.dart';
import 'manager_navigation_bar.dart';
import 'responsive_scaffold.dart';

/// Cadre commun des onglets : barre latérale à partir de 700 px, barre du bas
/// en dessous. Le demandeur a 3 onglets, le technicien en a 3, le responsable
/// et l'administrateur en ont 4.
final managementNavigationIndex = ValueNotifier<int>(0);

class AppShell extends StatelessWidget {
  const AppShell({super.key, required this.shell, required this.location});

  final StatefulNavigationShell shell;

  /// Route courante, pour allumer la bonne entrée de la barre latérale.
  final String location;

  void _go(BuildContext context, NavEntry tab) {
    final auth = context.read<AuthBloc>().state;
    if (auth is AuthLoggedIn && auth.user.canManageTickets) {
      managementNavigationIndex.value = tab.branch ?? 0;
    }
    final branch = tab.branch;
    if (branch == null) {
      context.go(tab.route);
      return;
    }
    shell.goBranch(branch, initialLocation: branch == shell.currentIndex);
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthBloc>().state;
    if (auth is! AuthLoggedIn) return const Scaffold();
    final role = auth.user.role;
    final t = context.watch<SettingsCubit>().state.t;

    // La barre latérale n'affiche pas « Profil » : il vit dans son pied. La
    // barre du bas garde ses quatre onglets, exactement comme avant.
    final sidebarTabs = roleTabs(role, t);
    final profile = NavEntry(
      icon: 'user',
      label: t('Profil'),
      route: '/profile',
      branch: 3,
      prefixes: const ['/profile'],
    );
    final mobileTabs = [...sidebarTabs, profile];
    final found = mobileTabs.indexWhere(
      (tab) => tab.branch == shell.currentIndex,
    );
    final selected = found < 0 ? 0 : found;
    final showFab = role == UserRole.reporter;

    final fab = FloatingActionButton(
      onPressed: () => context.push('/report'),
      tooltip: t('Nouveau signalement'),
      backgroundColor: AppColors.brand,
      foregroundColor: AppColors.ink,
      child: const AppIcon(
        'plus',
        size: 26,
        color: AppColors.ink,
        strokeWidth: 3,
      ),
    );

    return ResponsiveScaffold(
      user: auth.user,
      location: location,
      tabs: sidebarTabs,
      onSelectTab: (tab) => _go(context, tab),
      body: shell,
      mobileDrawer: role == UserRole.manager || role == UserRole.admin
          ? ManagementDrawer(user: auth.user)
          : null,
      mobileFab: showFab ? fab : null,
      mobileBottomBar: role == UserRole.reporter
          ? NavigationBar(
              selectedIndex: selected,
              onDestinationSelected: (i) => _go(context, mobileTabs[i]),
              backgroundColor: Colors.white,
              indicatorColor: const Color(0xFFFFE596),
              destinations: [
                for (final tab in mobileTabs)
                  NavigationDestination(
                    icon: AppIcon(tab.icon, size: 22, color: AppColors.ink2),
                    selectedIcon: AppIcon(
                      tab.icon,
                      size: 22,
                      color: AppColors.ink,
                    ),
                    label: tab.label,
                  ),
              ],
            )
          : ManagerNavigationBar(
              icons: role == UserRole.technician
                  ? const [
                      LucideIcons.house,
                      LucideIcons.wrench,
                      LucideIcons.userRound,
                    ]
                  : const [
                      LucideIcons.house,
                      LucideIcons.clipboardList,
                      LucideIcons.wrench,
                      LucideIcons.userRound,
                    ],
              selected: selected,
              labels: mobileTabs.map((tab) => tab.label).toList(),
              onSelected: (i) => _go(context, mobileTabs[i]),
            ),
    );
  }
}

Future<void> showManagementDrawer(BuildContext context, AppUser user) async {
  final path = await showGeneralDialog<String>(
    context: context,
    barrierDismissible: true,
    barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
    barrierColor: Colors.black.withValues(alpha: .45),
    transitionDuration: const Duration(milliseconds: 400),
    pageBuilder: (context, animation, secondaryAnimation) => Align(
      alignment: Alignment.centerLeft,
      child: ManagementDrawer(user: user),
    ),
    transitionBuilder: (context, animation, secondaryAnimation, child) =>
        SlideTransition(
          position: Tween<Offset>(begin: const Offset(-1, 0), end: Offset.zero)
              .animate(
                CurvedAnimation(
                  parent: animation,
                  curve: Curves.easeOutCubic,
                  reverseCurve: Curves.easeInCubic,
                ),
              ),
          child: child,
        ),
  );
  if (path != null && context.mounted) context.push(path);
}

class ManagementDrawer extends StatelessWidget {
  const ManagementDrawer({super.key, required this.user});
  final AppUser user;
  void _open(BuildContext context, String path) {
    Navigator.of(context).pop(path);
  }

  @override
  Widget build(BuildContext context) {
    final t = context.watch<SettingsCubit>().state.t;
    final items = managementEntries(user, t);
    return Drawer(
      width: (MediaQuery.sizeOf(context).width * .82).clamp(0, 340),
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.horizontal(right: Radius.circular(22)),
      ),
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 16, 8, 14),
              child: Row(
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    decoration: const BoxDecoration(
                      color: Color(0xffFFF3CD),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(LucideIcons.userRound, size: 22),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          t(
                            user.isAdmin
                                ? 'Espace Administrateur'
                                : 'Espace Manager',
                          ),
                          style: AppText.body(14, weight: FontWeight.w700),
                        ),
                        Text(
                          t('Gestion du campus'),
                          style: AppText.body(11, color: AppColors.mute),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Fermer',
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(LucideIcons.x, size: 19),
                  ),
                ],
              ),
            ),
            const Divider(height: 1, color: Color(0xffe8e8e8)),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
              child: Text(
                t('GESTION DU CAMPUS'),
                style: AppText.body(
                  10,
                  weight: FontWeight.w600,
                  color: AppColors.mute,
                ),
              ),
            ),
            for (final item in items)
              ListTile(
                dense: true,
                minLeadingWidth: 20,
                horizontalTitleGap: 12,
                contentPadding: const EdgeInsets.symmetric(horizontal: 20),
                leading: AppIcon(item.icon, size: 20, color: AppColors.ink),
                title: Text(
                  item.label,
                  style: AppText.body(13, weight: FontWeight.w500),
                ),
                trailing: const Icon(
                  LucideIcons.chevronRight,
                  size: 16,
                  color: AppColors.mute,
                ),
                onTap: () => _open(context, item.route),
              ),
            const Spacer(),
            const Divider(height: 1, color: Color(0xffe8e8e8)),
            ListTile(
              dense: true,
              contentPadding: const EdgeInsets.symmetric(horizontal: 20),
              leading: const Icon(
                LucideIcons.logOut,
                size: 20,
                color: Color(0xffc43b35),
              ),
              title: Text(
                t('Se déconnecter'),
                style: AppText.body(
                  13,
                  weight: FontWeight.w600,
                  color: const Color(0xffc43b35),
                ),
              ),
              onTap: () async {
                final ok = await showFxDialog<bool>(
                  context,
                  icon: 'logout',
                  title: t('Se déconnecter ?'),
                  text: t('Voulez-vous vraiment vous déconnecter ?'),
                  actions: (dialogContext) => [
                    OutlinedButton(
                      onPressed: () => Navigator.pop(dialogContext, false),
                      child: FittedBox(child: Text(t('Annuler'))),
                    ),
                    FilledButton(
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.ink,
                        foregroundColor: Colors.white,
                      ),
                      onPressed: () => Navigator.pop(dialogContext, true),
                      child: FittedBox(child: Text(t('Se déconnecter'))),
                    ),
                  ],
                );
                if (ok == true && context.mounted) {
                  Navigator.of(context).pop();
                  context.read<AuthBloc>().add(const AuthLogoutRequested());
                }
              },
            ),
            Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: Center(
                child: Text(
                  'FixIt · Version 1.0',
                  style: AppText.body(10, color: AppColors.mute),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
