import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../features/auth/domain/entities/app_user.dart';
import '../../features/auth/presentation/bloc/auth_bloc.dart';
import '../../features/profile/presentation/cubit/settings_cubit.dart';
import '../icons/app_icon.dart';
import '../responsive/responsive.dart';
import '../theme/app_colors.dart';
import '../theme/app_text.dart';
import '../widgets/fixit_logo.dart';
import '../widgets/fx_avatar.dart';
import '../widgets/fx_button.dart';
import '../widgets/fx_overlays.dart';

/// Une entrée de navigation de la barre latérale.
///
/// [branch] est l'index de branche du `StatefulShellRoute` quand l'entrée
/// correspond à un onglet ; il reste nul pour les pages de gestion, ouvertes
/// par leur route. [prefixes] sert à allumer l'entrée d'après la route réelle
/// (`/places/12` allume « Lieux et salles »).
class NavEntry {
  const NavEntry({
    required this.icon,
    required this.label,
    required this.route,
    this.branch,
    this.prefixes = const [],
  });

  final String icon;
  final String label;
  final String route;
  final int? branch;
  final List<String> prefixes;

  bool isActive(String location) => prefixes.any(
    (prefix) => location == prefix || location.startsWith('$prefix/'),
  );
}

/// Onglets du rôle, sans « Profil » : le profil passe par le pied de la barre.
List<NavEntry> roleTabs(UserRole role, String Function(String) t) =>
    switch (role) {
      UserRole.reporter => [
        NavEntry(
          icon: 'home',
          label: t('Accueil'),
          route: '/home',
          branch: 0,
          prefixes: const ['/home'],
        ),
        NavEntry(
          icon: 'bell',
          label: t('Activité'),
          route: '/my-reports',
          branch: 1,
          prefixes: const ['/my-reports'],
        ),
      ],
      UserRole.technician => [
        NavEntry(
          icon: 'home',
          label: t('Accueil'),
          route: '/home',
          branch: 0,
          prefixes: const ['/home'],
        ),
        NavEntry(
          icon: 'wrench',
          label: t('Interventions'),
          route: '/my-reports',
          branch: 1,
          prefixes: const ['/my-reports', '/history'],
        ),
      ],
      UserRole.manager || UserRole.admin => [
        NavEntry(
          icon: 'home',
          label: t('Accueil'),
          route: '/home',
          branch: 0,
          prefixes: const ['/home'],
        ),
        NavEntry(
          icon: 'bell',
          label: t('Signalements'),
          route: '/my-reports',
          branch: 1,
          prefixes: const ['/my-reports'],
        ),
        NavEntry(
          icon: 'wrench',
          label: t('Interventions'),
          route: '/manager-interventions',
          branch: 2,
          prefixes: const ['/manager-interventions'],
        ),
      ],
    };

/// Entrées de gestion : une seule liste, consommée par le tiroir mobile et par
/// la barre latérale.
List<NavEntry> managementEntries(AppUser user, String Function(String) t) => [
  if (user.isAdmin)
    NavEntry(
      icon: 'users',
      label: t('Gestion des utilisateurs'),
      route: '/admin/users',
      prefixes: const ['/admin/users'],
    )
  else
    NavEntry(
      icon: 'users',
      label: t('Techniciens'),
      route: '/technicians',
      prefixes: const ['/technicians'],
    ),
  NavEntry(
    icon: 'building',
    label: t('Lieux et salles'),
    route: '/places',
    prefixes: const ['/places'],
  ),
  NavEntry(
    icon: 'list',
    label: t('Catégories de pannes'),
    route: '/categories',
    prefixes: const ['/categories'],
  ),
  NavEntry(
    icon: 'chart',
    label: t('Statistiques'),
    route: '/stats',
    prefixes: const ['/stats'],
  ),
  if (user.isAdmin)
    NavEntry(
      icon: 'key',
      label: t('Gestion des rôles'),
      route: '/roles',
      prefixes: const ['/roles'],
    ),
];

/// Barre latérale unique : remplace la barre du bas et le menu burger dès
/// 700 px. Repliée (icônes seules) de 700 à 1199 px, étendue au-delà.
class AppSidebar extends StatelessWidget {
  const AppSidebar({
    super.key,
    required this.user,
    required this.location,
    required this.tabs,
    required this.onSelectTab,
  });

  final AppUser user;
  final String location;
  final List<NavEntry> tabs;
  final ValueChanged<NavEntry> onSelectTab;

  @override
  Widget build(BuildContext context) {
    final extended =
        MediaQuery.sizeOf(context).width >= Breakpoints.extendedRail;
    final t = context.watch<SettingsCubit>().state.t;
    final gestion = user.canManageTickets
        ? managementEntries(user, t)
        : const <NavEntry>[];

    return Container(
      width: extended ? Breakpoints.railExtended : Breakpoints.railCollapsed,
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(right: BorderSide(color: AppColors.line)),
      ),
      child: SafeArea(
        right: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _logo(extended),
            if (user.isReporter) _reportButton(context, extended, t),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final tab in tabs)
                    _SidebarEntry(
                      icon: tab.icon,
                      label: tab.label,
                      extended: extended,
                      active: tab.isActive(location),
                      onTap: () => onSelectTab(tab),
                    ),
                  if (gestion.isNotEmpty) _separator(extended, t),
                  for (final entry in gestion)
                    _SidebarEntry(
                      icon: entry.icon,
                      label: entry.label,
                      extended: extended,
                      active: entry.isActive(location),
                      onTap: () => context.go(entry.route),
                    ),
                ],
              ),
            ),
            const Spacer(),
            const Divider(height: 1, color: AppColors.line),
            _userBlock(context, extended, t),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10),
              child: _SidebarEntry(
                icon: 'logout',
                label: t('Se déconnecter'),
                extended: extended,
                active: false,
                color: const Color(0xffc43b35),
                onTap: () => _logout(context, t),
              ),
            ),
            if (extended)
              Padding(
                padding: const EdgeInsets.only(top: 6, bottom: 14),
                child: Center(
                  child: Text(
                    'FixIt · Version 1.0',
                    style: AppText.body(10, color: AppColors.mute),
                  ),
                ),
              )
            else
              const SizedBox(height: 10),
          ],
        ),
      ),
    );
  }

  Widget _logo(bool extended) => Padding(
    padding: EdgeInsets.fromLTRB(extended ? 16 : 0, 14, extended ? 16 : 0, 16),
    child: extended
        ? const FixitLogo(size: 20)
        : Center(
            child: Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: AppColors.brand,
                borderRadius: BorderRadius.circular(11),
              ),
              alignment: Alignment.center,
              child: const AppIcon('wrench', size: 18, color: AppColors.ink),
            ),
          ),
  );

  Widget _reportButton(
    BuildContext context,
    bool extended,
    String Function(String) t,
  ) {
    void open() => context.push('/report');
    if (extended) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(12, 0, 12, 14),
        child: FxButton(
          label: t('Signaler une panne'),
          icon: 'plus',
          small: true,
          expand: true,
          onPressed: open,
        ),
      );
    }
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Center(
        child: Tooltip(
          message: t('Signaler une panne'),
          child: Material(
            color: AppColors.brand,
            borderRadius: BorderRadius.circular(12),
            child: InkWell(
              borderRadius: BorderRadius.circular(12),
              focusColor: const Color(0x33FFC400),
              onTap: open,
              child: const SizedBox(
                width: 44,
                height: 44,
                child: AppIcon(
                  'plus',
                  size: 20,
                  color: AppColors.ink,
                  strokeWidth: 2.4,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _separator(bool extended, String Function(String) t) => extended
      ? Padding(
          padding: const EdgeInsets.fromLTRB(6, 16, 6, 8),
          child: Text(
            t('GESTION'),
            style: AppText.body(
              10,
              weight: FontWeight.w600,
              color: AppColors.mute,
              letterSpacing: .8,
            ),
          ),
        )
      : const Padding(
          padding: EdgeInsets.symmetric(vertical: 10, horizontal: 8),
          child: Divider(height: 1, color: AppColors.line),
        );

  Widget _userBlock(
    BuildContext context,
    bool extended,
    String Function(String) t,
  ) {
    final block = InkWell(
      borderRadius: BorderRadius.circular(12),
      focusColor: const Color(0x33FFC400),
      onTap: () => context.go('/profile'),
      child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: extended ? 12 : 0,
          vertical: 10,
        ),
        child: extended
            ? Row(
                children: [
                  FxAvatar(user.name, size: 34),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          user.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppText.body(12.5, weight: FontWeight.w600),
                        ),
                        Text(
                          t(user.role.label),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppText.body(11, color: AppColors.mute),
                        ),
                      ],
                    ),
                  ),
                ],
              )
            : Center(child: FxAvatar(user.name, size: 32)),
      ),
    );
    return extended
        ? block
        : Tooltip(
            message: '${user.name} · ${t(user.role.label)}',
            child: block,
          );
  }

  Future<void> _logout(BuildContext context, String Function(String) t) async {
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
      context.read<AuthBloc>().add(const AuthLogoutRequested());
    }
  }
}

/// Ligne cliquable de la barre latérale : fond jaune et trait noir de 3 px sur
/// la tranche gauche quand l'entrée est active.
class _SidebarEntry extends StatelessWidget {
  const _SidebarEntry({
    required this.icon,
    required this.label,
    required this.extended,
    required this.active,
    required this.onTap,
    this.color,
  });

  final String icon;
  final String label;
  final bool extended;
  final bool active;
  final VoidCallback onTap;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final fg = color ?? (active ? AppColors.ink : AppColors.ink2);
    final row = SizedBox(
      height: 44,
      child: Row(
        mainAxisAlignment: extended
            ? MainAxisAlignment.start
            : MainAxisAlignment.center,
        children: [
          AppIcon(icon, size: 21, color: fg),
          if (extended) ...[
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppText.body(
                  13,
                  weight: active ? FontWeight.w600 : FontWeight.w500,
                  color: color ?? AppColors.ink,
                ),
              ),
            ),
          ],
        ],
      ),
    );

    final body = Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Container(
        decoration: BoxDecoration(
          color: active ? const Color(0xFFFFE596) : Colors.transparent,
          borderRadius: BorderRadius.circular(10),
          border: active
              ? const Border(left: BorderSide(color: AppColors.ink, width: 3))
              : null,
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(10),
            focusColor: const Color(0x33FFC400),
            hoverColor: const Color(0x14FFC400),
            onTap: onTap,
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: extended ? 11 : 0),
              child: row,
            ),
          ),
        ),
      ),
    );

    return extended ? body : Tooltip(message: label, child: body);
  }
}
