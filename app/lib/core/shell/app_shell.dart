import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../features/auth/domain/entities/app_user.dart';
import '../../features/auth/presentation/bloc/auth_bloc.dart';
import '../../features/profile/presentation/cubit/settings_cubit.dart';
import '../icons/app_icon.dart';
import '../responsive/responsive.dart';
import '../theme/app_colors.dart';
import '../theme/app_text.dart';
import '../widgets/fixit_logo.dart';
import '../widgets/fx_overlays.dart';
import 'manager_navigation_bar.dart';

/// Cadre commun des onglets : barre du bas sur téléphone, colonne à gauche sur grand écran.
/// Le demandeur a 3 onglets, le technicien et le responsable en ont 4.
/// Le demandeur a un bouton « + » ; le responsable a un tiroir (menu).
final managementNavigationIndex = ValueNotifier<int>(0);

class AppShell extends StatelessWidget {
  const AppShell({super.key, required this.shell});

  final StatefulNavigationShell shell;

  /// [branch] est l'index de la branche du routeur ; [path] sert aux routes qui
  /// partagent la même branche (Historique / Interventions du responsable).
  List<({String icon, String label, int branch, String? path})> _tabs(
    UserRole role,
    String Function(String) t,
  ) => [
    (icon: 'home', label: t('Accueil'), branch: 0, path: null),
    (
      icon: 'bell',
      label: t(
        role == UserRole.reporter
            ? 'Activité'
            : role == UserRole.technician
            ? 'Interventions'
            : 'Signalements',
      ),
      branch: 1,
      path: null,
    ),
    if (role == UserRole.reporter || role == UserRole.technician)
      (icon: 'user', label: t('Profil'), branch: 3, path: null)
    else ...[
      (
        icon: 'wrench',
        label: t('Interventions'),
        branch: 2,
        path: '/manager-interventions',
      ),
      (icon: 'user', label: t('Profil'), branch: 3, path: null),
    ],
  ];

  void _go(
    BuildContext context,
    int i,
    List<({String icon, String label, int branch, String? path})> tabs,
  ) {
    final tab = tabs[i];
    final auth = context.read<AuthBloc>().state;
    if (auth is AuthLoggedIn && auth.user.canManageTickets) {
      managementNavigationIndex.value = i;
    }
    if (tab.path != null) {
      context.go(tab.path!);
      return;
    }
    shell.goBranch(
      tab.branch,
      initialLocation: tab.branch == shell.currentIndex,
    );
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthBloc>().state;
    if (auth is! AuthLoggedIn) return const Scaffold();
    final role = auth.user.role;
    final t = context.watch<SettingsCubit>().state.t;
    final tabs = _tabs(role, t);
    final found = tabs.indexWhere((tab) => tab.branch == shell.currentIndex);
    final selected = found < 0 ? 0 : found;
    final wide = context.isWide;
    final desktop = context.isDesktop;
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

    return Scaffold(
      drawerEnableOpenDragGesture: false,
      drawerScrimColor: Colors.black.withValues(alpha: .45),
      drawer: role == UserRole.manager || role == UserRole.admin
          ? ManagementDrawer(user: auth.user)
          : null,
      body: wide
          ? Row(
              children: [
                NavigationRail(
                  selectedIndex: selected,
                  onDestinationSelected: (i) => _go(context, i, tabs),
                  extended: desktop,
                  labelType: NavigationRailLabelType.all,
                  backgroundColor: Colors.white,
                  indicatorColor: const Color(0xFFFFE596),
                  leading: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    child: Column(
                      children: [
                        const FixitLogo(size: 20),
                        if (showFab) ...[const SizedBox(height: 16), fab],
                      ],
                    ),
                  ),
                  destinations: [
                    for (final tab in tabs)
                      NavigationRailDestination(
                        icon: AppIcon(
                          tab.icon,
                          size: 22,
                          color: AppColors.ink2,
                        ),
                        selectedIcon: AppIcon(
                          tab.icon,
                          size: 22,
                          color: AppColors.ink,
                        ),
                        label: Text(tab.label),
                      ),
                  ],
                ),
                const VerticalDivider(width: 1, color: AppColors.line),
                Expanded(child: shell),
              ],
            )
          : shell,
      floatingActionButton: !wide && showFab ? fab : null,
      bottomNavigationBar: wide
          ? null
          : role == UserRole.manager ||
                role == UserRole.admin ||
                role == UserRole.technician
          ? ManagerNavigationBar(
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
              labels: tabs.map((tab) => tab.label).toList(),
              onSelected: (i) => _go(context, i, tabs),
            )
          : NavigationBar(
              selectedIndex: selected,
              onDestinationSelected: (i) => _go(context, i, tabs),
              backgroundColor: Colors.white,
              indicatorColor: const Color(0xFFFFE596),
              labelBehavior: role == UserRole.manager || role == UserRole.admin
                  ? NavigationDestinationLabelBehavior.alwaysHide
                  : NavigationDestinationLabelBehavior.alwaysShow,
              height: role == UserRole.manager || role == UserRole.admin
                  ? 68
                  : null,
              destinations: [
                for (final (index, tab) in tabs.indexed)
                  NavigationDestination(
                    icon: role == UserRole.manager || role == UserRole.admin
                        ? Icon(
                            [
                              LucideIcons.house,
                              LucideIcons.clipboardList,
                              LucideIcons.wrench,
                              LucideIcons.userRound,
                            ][index],
                            size: 22,
                            color: AppColors.ink2,
                          )
                        : AppIcon(tab.icon, size: 22, color: AppColors.ink2),
                    selectedIcon:
                        role == UserRole.manager || role == UserRole.admin
                        ? Icon(
                            [
                              LucideIcons.house,
                              LucideIcons.clipboardList,
                              LucideIcons.wrench,
                              LucideIcons.userRound,
                            ][index],
                            size: 22,
                            color: AppColors.ink,
                          )
                        : AppIcon(tab.icon, size: 22, color: AppColors.ink),
                    label: tab.label,
                  ),
              ],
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
    final items = <(IconData, String, String)>[
      if (user.isAdmin)
        (LucideIcons.usersRound, 'Gestion des utilisateurs', '/admin/users')
      else
        (LucideIcons.usersRound, 'Techniciens', '/technicians'),
      (LucideIcons.building2, 'Lieux et salles', '/places'),
      (LucideIcons.layers, 'Catégories de pannes', '/categories'),
      (LucideIcons.chartNoAxesColumn, 'Statistiques', '/stats'),
    ];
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
                leading: Icon(item.$1, size: 20, color: AppColors.ink),
                title: Text(
                  t(item.$2),
                  style: AppText.body(13, weight: FontWeight.w500),
                ),
                trailing: const Icon(
                  LucideIcons.chevronRight,
                  size: 16,
                  color: AppColors.mute,
                ),
                onTap: () => _open(context, item.$3),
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
