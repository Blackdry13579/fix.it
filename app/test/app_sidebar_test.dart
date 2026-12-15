import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:fixit_app/core/shell/app_sidebar.dart';
import 'package:fixit_app/core/shell/responsive_scaffold.dart';
import 'package:fixit_app/features/auth/domain/entities/app_user.dart';
import 'package:fixit_app/features/profile/presentation/cubit/settings_cubit.dart';

const _manager = AppUser(
  id: 'u1',
  name: 'Salif Traore',
  email: 'salif.traore@campus.bf',
  role: UserRole.manager,
);

const _reporter = AppUser(
  id: 'u2',
  name: 'Aminata Ouedraogo',
  email: 'aminata.ouedraogo@campus.bf',
  role: UserRole.reporter,
);

Widget _harness({
  required double width,
  required AppUser user,
  String location = '/home',
  Widget? bottom,
  ValueChanged<NavEntry>? onSelectTab,
}) {
  final tabs = roleTabs(user.role, (text) => text);
  return MaterialApp(
    home: BlocProvider<SettingsCubit>(
      create: (_) => SettingsCubit(),
      child: ResponsiveScaffold(
        user: user,
        location: location,
        tabs: tabs,
        onSelectTab: onSelectTab ?? (_) {},
        body: const Center(child: Text('CONTENU')),
        mobileBottomBar: bottom,
      ),
    ),
  );
}

Future<void> _setWidth(
  WidgetTester tester,
  double width, {
  double height = 820,
}) async {
  tester.view.physicalSize = Size(width, height);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

void main() {
  testWidgets('sous 700 px : barre du bas, pas de barre latérale', (
    tester,
  ) async {
    await _setWidth(tester, 699);
    await tester.pumpWidget(
      _harness(
        width: 699,
        user: _manager,
        bottom: const SizedBox(height: 65, child: Text('BARRE MOBILE')),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(AppSidebar), findsNothing);
    expect(find.text('BARRE MOBILE'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('700 à 1199 px : barre latérale repliée de 72 px', (
    tester,
  ) async {
    await _setWidth(tester, 700);
    await tester.pumpWidget(_harness(width: 700, user: _manager));
    await tester.pumpAndSettle();
    expect(find.byType(AppSidebar), findsOneWidget);
    expect(tester.getSize(find.byType(AppSidebar)).width, 72);
    expect(find.text('CONTENU'), findsOneWidget);
    // Replié : les libellés ne sont pas affichés, seulement en infobulle.
    expect(find.text('Accueil'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('1199 px : encore repliée', (tester) async {
    await _setWidth(tester, 1199);
    await tester.pumpWidget(_harness(width: 1199, user: _manager));
    await tester.pumpAndSettle();
    expect(tester.getSize(find.byType(AppSidebar)).width, 72);
    expect(tester.takeException(), isNull);
  });

  testWidgets('1200 px : barre latérale étendue de 256 px', (tester) async {
    await _setWidth(tester, 1200);
    await tester.pumpWidget(_harness(width: 1200, user: _manager));
    await tester.pumpAndSettle();
    expect(tester.getSize(find.byType(AppSidebar)).width, 256);
    expect(find.text('Accueil'), findsOneWidget);
    expect(find.text('Signalements'), findsOneWidget);
    expect(find.text('Interventions'), findsOneWidget);
    // Le profil n'est pas un onglet : il vit dans le pied.
    expect(find.text('Profil'), findsNothing);
    expect(find.text('GESTION'), findsOneWidget);
    expect(find.text('Lieux et salles'), findsOneWidget);
    expect(find.text('Se déconnecter'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('le responsable voit les entrées de gestion, pas le demandeur', (
    tester,
  ) async {
    await _setWidth(tester, 1280);
    await tester.pumpWidget(_harness(width: 1280, user: _manager));
    await tester.pumpAndSettle();
    expect(find.text('Techniciens'), findsOneWidget);
    expect(find.text('Statistiques'), findsOneWidget);
    expect(find.text('Gestion des rôles'), findsNothing);

    await tester.pumpWidget(_harness(width: 1280, user: _reporter));
    await tester.pumpAndSettle();
    expect(find.text('Techniciens'), findsNothing);
    expect(find.text('GESTION'), findsNothing);
    expect(find.text('Signaler une panne'), findsOneWidget);
    expect(find.text('Activité'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('l\'administrateur voit les utilisateurs et les rôles', (
    tester,
  ) async {
    const admin = AppUser(
      id: 'u3',
      name: 'Admin Campus',
      email: 'admin@gmail.com',
      role: UserRole.admin,
    );
    await _setWidth(tester, 1280);
    await tester.pumpWidget(_harness(width: 1280, user: admin));
    await tester.pumpAndSettle();
    expect(find.text('Gestion des utilisateurs'), findsOneWidget);
    expect(find.text('Gestion des rôles'), findsOneWidget);
    expect(find.text('Techniciens'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('un onglet de la barre latérale rappelle la navigation', (
    tester,
  ) async {
    await _setWidth(tester, 1280);
    NavEntry? tapped;
    await tester.pumpWidget(
      _harness(
        width: 1280,
        user: _manager,
        onSelectTab: (entry) => tapped = entry,
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Signalements'));
    expect(tapped?.route, '/my-reports');
    expect(tapped?.branch, 1);
  });

  testWidgets('aucun débordement de 700 à 1920 px', (tester) async {
    for (final width in [700, 768, 1099, 1100, 1199, 1200, 1440, 1920]) {
      await _setWidth(tester, width.toDouble());
      await tester.pumpWidget(
        _harness(width: width.toDouble(), user: _manager),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: 'débordement à $width px');
    }
  });
}
