import 'package:flutter/material.dart';

import '../../../../core/icons/app_icon.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text.dart';
import '../../../../core/widgets/fixit_logo.dart';

/// Panneau de marque des écrans d'entrée : à gauche sur ordinateur.
///
/// Fond noir, logo clair et trois arguments. Il n'est jamais monté en dessous
/// de 1200 px : le téléphone et la tablette gardent la colonne actuelle.
class AuthBrandPanel extends StatelessWidget {
  const AuthBrandPanel({super.key});

  static const _arguments = [
    ('target', 'Signalez', 'Une panne décrite en quelques étapes.'),
    ('clock', 'Suivez', 'L’avancement, du signalement à la réparation.'),
    ('bell', 'Restez informé', 'Chaque étape vous est notifiée.'),
  ];

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      key: const ValueKey('auth-brand-panel'),
      color: AppColors.ink,
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(56, 44, 56, 36),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const FixitLogo(size: 24, light: true),
              const Spacer(),
              Text(
                'Le campus,\nréparé ensemble.',
                style: AppText.display(
                  42,
                  weight: FontWeight.w800,
                  color: Colors.white,
                  height: 1.08,
                  letterSpacing: -1.4,
                ),
              ),
              const SizedBox(height: 18),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 390),
                child: Text(
                  'Un signalement, un technicien, une réparation : FixIt relie '
                  'les étudiants et les équipes techniques du campus.',
                  style: AppText.body(15, color: Colors.white70, height: 1.5),
                ),
              ),
              const SizedBox(height: 38),
              for (final (icon, title, text) in _arguments)
                Padding(
                  padding: const EdgeInsets.only(bottom: 20),
                  child: _Argument(icon: icon, title: title, text: text),
                ),
              const Spacer(),
              Text(
                'FixIt · Version 1.0',
                style: AppText.body(11, color: Colors.white38),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Argument extends StatelessWidget {
  const _Argument({
    required this.icon,
    required this.title,
    required this.text,
  });

  final String icon;
  final String title;
  final String text;

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: .07),
          borderRadius: BorderRadius.circular(13),
        ),
        child: Center(child: AppIcon(icon, size: 18, color: AppColors.brand)),
      ),
      const SizedBox(width: 14),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: AppText.body(
                13.5,
                weight: FontWeight.w700,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              text,
              style: AppText.body(12.5, color: Colors.white60, height: 1.4),
            ),
          ],
        ),
      ),
    ],
  );
}
