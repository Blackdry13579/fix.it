import 'package:flutter/material.dart';

import '../../features/auth/domain/entities/app_user.dart';
import '../responsive/responsive.dart';
import 'app_sidebar.dart';

/// Cadre unique de l'application connectée.
///
/// - moins de 700 px : barre du bas + tiroir, comme avant ;
/// - 700 px et plus : barre latérale (replied 72 px, étendue 256 px).
///
/// La largeur réellement disponible est exposée aux pages par [LayoutMetrics]
/// pour que les grilles et les marges ne dépendent plus de la largeur de la
/// fenêtre (rail compris).
class ResponsiveScaffold extends StatelessWidget {
  const ResponsiveScaffold({
    super.key,
    required this.user,
    required this.location,
    required this.tabs,
    required this.onSelectTab,
    required this.body,
    this.mobileDrawer,
    this.mobileBottomBar,
    this.mobileFab,
  });

  final AppUser user;

  /// Route courante, pour allumer l'entrée correspondante.
  final String location;
  final List<NavEntry> tabs;

  /// Appelé pour un onglet (l'appelant décide : `goBranch` ou `go`).
  final ValueChanged<NavEntry> onSelectTab;
  final Widget body;
  final Widget? mobileDrawer;
  final Widget? mobileBottomBar;
  final Widget? mobileFab;

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.sizeOf(context).width < Breakpoints.rail) {
      return Scaffold(
        drawerEnableOpenDragGesture: false,
        drawerScrimColor: Colors.black.withValues(alpha: .45),
        drawer: mobileDrawer,
        body: body,
        bottomNavigationBar: mobileBottomBar,
        floatingActionButton: mobileFab,
      );
    }
    return Scaffold(
      body: Row(
        children: [
          AppSidebar(
            user: user,
            location: location,
            tabs: tabs,
            onSelectTab: onSelectTab,
          ),
          Expanded(
            child: LayoutBuilder(
              builder: (context, constraints) => LayoutMetrics(
                availableWidth: constraints.maxWidth,
                child: body,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
