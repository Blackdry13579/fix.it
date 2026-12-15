import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:fixit_app/features/auth/presentation/pages/auth_top_bar.dart';
import 'package:fixit_app/features/auth/presentation/pages/onboarding_page.dart';
import 'package:fixit_app/features/auth/presentation/pages/welcome_page.dart';

Future<void> _pumpAt(WidgetTester tester, Size size, Widget page) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(MaterialApp(home: page));
  await tester.pump();
}

void main() {
  group('écrans d’entrée — téléphone et tablette', () {
    for (final width in [390.0, 768.0, 1199.0]) {
      testWidgets('pas de panneau de marque à ${width.toInt()} px', (
        tester,
      ) async {
        await _pumpAt(
          tester,
          Size(width, 900),
          const AuthPageBody(
            footer: Text('pied'),
            children: [SizedBox(height: 40), Text('Sign In')],
          ),
        );
        expect(find.byKey(const ValueKey('auth-desktop-split')), findsNothing);
        expect(find.byKey(const ValueKey('auth-brand-panel')), findsNothing);
        expect(find.text('Sign In'), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }
  });

  group('connexion / inscription — ordinateur', () {
    for (final width in [1200.0, 1440.0]) {
      testWidgets('découpe 50/50 à ${width.toInt()} px', (tester) async {
        await _pumpAt(
          tester,
          Size(width, 900),
          const AuthPageBody(
            footer: Text('pied'),
            children: [SizedBox(height: 40), Text('Sign In')],
          ),
        );
        expect(
          find.byKey(const ValueKey('auth-desktop-split')),
          findsOneWidget,
        );
        final panel = tester.getSize(
          find.byKey(const ValueKey('auth-brand-panel')),
        );
        expect(panel.width, closeTo(width / 2, 1));
        final form = tester.getSize(find.text('Sign In'));
        expect(form.width, lessThanOrEqualTo(420));
        expect(tester.takeException(), isNull);
      });
    }
  });

  group('présentation', () {
    testWidgets('téléphone : colonne centrée, pas de découpe', (tester) async {
      await _pumpAt(tester, const Size(390, 844), const OnboardingPage());
      expect(find.byKey(const ValueKey('onboarding-desktop')), findsNothing);
      expect(find.byType(PageView), findsOneWidget);
      expect(find.text('Continuer'), findsOneWidget);
      expect(find.text('Passer'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('ordinateur : illustration à gauche sur 55 %', (tester) async {
      await _pumpAt(tester, const Size(1440, 900), const OnboardingPage());
      expect(find.byKey(const ValueKey('onboarding-desktop')), findsOneWidget);
      final illustration = tester.getSize(
        find.byKey(const ValueKey('onboarding-illustration-0')),
      );
      final ratio = illustration.width / 1440;
      expect(ratio, greaterThanOrEqualTo(.5));
      expect(ratio, lessThanOrEqualTo(.56));
      expect(find.text('Continuer'), findsOneWidget);
      // « Passer » reste en haut à droite de l'écran.
      final passer = tester.getTopRight(find.text('Passer'));
      expect(passer.dx, greaterThan(1300));
      expect(passer.dy, lessThan(120));
      expect(tester.takeException(), isNull);
    });
  });

  group('bienvenue', () {
    testWidgets('téléphone : colonne 520', (tester) async {
      await _pumpAt(tester, const Size(390, 844), const WelcomePage());
      expect(find.byKey(const ValueKey('welcome-desktop')), findsNothing);
      expect(find.text('Se connecter'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('ordinateur : carte de 960 px et boutons côte à côte', (
      tester,
    ) async {
      await _pumpAt(tester, const Size(1440, 900), const WelcomePage());
      final card = tester.getSize(
        find.byKey(const ValueKey('welcome-desktop')),
      );
      expect(card.width, lessThanOrEqualTo(960));
      expect(card.width, greaterThan(800));
      final login = tester.getTopLeft(find.text('Se connecter'));
      final register = tester.getTopLeft(find.text('Créer un compte'));
      expect((login.dy - register.dy).abs(), lessThan(1));
      expect(register.dx, greaterThan(login.dx));
      expect(tester.takeException(), isNull);
    });
  });
}
