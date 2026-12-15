import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/icons/app_icon.dart';
import '../../../../core/responsive/responsive.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text.dart';
import '../../../../core/widgets/fixit_logo.dart';
import '../../../../core/widgets/fx_button.dart';

class WelcomePage extends StatelessWidget {
  const WelcomePage({super.key});

  static const _benefits = [
    ('target', 'Signalez', 'Décrivez une panne en quelques étapes.'),
    ('clock', 'Suivez', 'Gardez un œil sur son avancement.'),
    ('bell', 'Restez informé', 'Retrouvez les nouvelles dans l’application.'),
  ];

  static const _title = 'Prenons soin\ndu campus,\nensemble.';

  static const _intro =
      'Une panne à signaler ? FixIt vous accompagne, du signalement à la réparation.';

  @override
  Widget build(BuildContext context) {
    if (context.isDesktop) return _desktop(context);
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: LayoutBuilder(
              builder: (context, constraints) => SingleChildScrollView(
                child: ConstrainedBox(
                  constraints: BoxConstraints(minHeight: constraints.maxHeight),
                  child: IntrinsicHeight(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(24, 18, 24, 28),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const FixitLogo(size: 19),
                          const SizedBox(height: 32),
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.fromLTRB(24, 26, 24, 28),
                            decoration: BoxDecoration(
                              color: const Color(0xFFF7F7F7),
                              borderRadius: BorderRadius.circular(30),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 7,
                                  ),
                                  decoration: BoxDecoration(
                                    color: AppColors.brand,
                                    borderRadius: BorderRadius.circular(100),
                                  ),
                                  child: Text(
                                    'BIENVENUE SUR FIXIT',
                                    style: AppText.body(
                                      10,
                                      weight: FontWeight.w800,
                                      letterSpacing: .8,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 22),
                                Text(
                                  _title,
                                  style: AppText.display(
                                    30,
                                    weight: FontWeight.w800,
                                    height: 1.17,
                                    letterSpacing: -1,
                                  ),
                                ),
                                const SizedBox(height: 14),
                                Text(
                                  _intro,
                                  style: AppText.body(
                                    14.5,
                                    color: AppColors.ink2,
                                    height: 1.5,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 28),
                          for (final (icon, title, description) in _benefits)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 18),
                              child: Row(
                                children: [
                                  Container(
                                    width: 44,
                                    height: 44,
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFF7F7F7),
                                      borderRadius: BorderRadius.circular(15),
                                    ),
                                    child: Center(
                                      child: AppIcon(
                                        icon,
                                        size: 20,
                                        color: AppColors.ink,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 14),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          title,
                                          style: AppText.body(
                                            14,
                                            weight: FontWeight.w700,
                                          ),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          description,
                                          style: AppText.body(
                                            12.5,
                                            color: AppColors.grey,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          const Spacer(),
                          const SizedBox(height: 12),
                          FxButton(
                            label: 'Se connecter',
                            expand: true,
                            onPressed: () => context.push('/login'),
                          ),
                          const SizedBox(height: 10),
                          FxButton(
                            label: 'Créer un compte',
                            style: FxButtonStyle.ghost,
                            expand: true,
                            onPressed: () => context.push('/register'),
                          ),
                          const SizedBox(height: 12),
                          Center(
                            child: Text(
                              'Un compte créé est un compte demandeur.',
                              textAlign: TextAlign.center,
                              style: AppText.body(12, color: AppColors.mute),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// Ordinateur : une carte de 960 px, titre à gauche et avantages en colonnes.
  Widget _desktop(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 48, vertical: 36),
            child: ConstrainedBox(
              key: const ValueKey('welcome-desktop'),
              constraints: const BoxConstraints(maxWidth: 960),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const FixitLogo(size: 22),
                  const SizedBox(height: 28),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.fromLTRB(40, 36, 40, 40),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF7F7F7),
                      borderRadius: BorderRadius.circular(36),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          flex: 5,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 7,
                                ),
                                decoration: BoxDecoration(
                                  color: AppColors.brand,
                                  borderRadius: BorderRadius.circular(100),
                                ),
                                child: Text(
                                  'BIENVENUE SUR FIXIT',
                                  style: AppText.body(
                                    10,
                                    weight: FontWeight.w800,
                                    letterSpacing: .8,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 22),
                              Text(
                                _title,
                                style: AppText.display(
                                  34,
                                  weight: FontWeight.w800,
                                  height: 1.14,
                                  letterSpacing: -1.2,
                                ),
                              ),
                              const SizedBox(height: 14),
                              Text(
                                _intro,
                                style: AppText.body(
                                  14.5,
                                  color: AppColors.ink2,
                                  height: 1.55,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 48),
                        Expanded(
                          flex: 6,
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              for (final (icon, title, description)
                                  in _benefits)
                                Expanded(
                                  child: Padding(
                                    padding: const EdgeInsets.only(right: 16),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Container(
                                          width: 44,
                                          height: 44,
                                          decoration: BoxDecoration(
                                            color: Colors.white,
                                            borderRadius: BorderRadius.circular(
                                              15,
                                            ),
                                          ),
                                          child: Center(
                                            child: AppIcon(
                                              icon,
                                              size: 20,
                                              color: AppColors.ink,
                                            ),
                                          ),
                                        ),
                                        const SizedBox(height: 14),
                                        Text(
                                          title,
                                          style: AppText.body(
                                            14,
                                            weight: FontWeight.w700,
                                          ),
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          description,
                                          style: AppText.body(
                                            12.5,
                                            color: AppColors.grey,
                                            height: 1.45,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 28),
                  Row(
                    children: [
                      Expanded(
                        child: FxButton(
                          label: 'Se connecter',
                          expand: true,
                          onPressed: () => context.push('/login'),
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: FxButton(
                          label: 'Créer un compte',
                          style: FxButtonStyle.ghost,
                          expand: true,
                          onPressed: () => context.push('/register'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Center(
                    child: Text(
                      'Un compte créé est un compte demandeur.',
                      textAlign: TextAlign.center,
                      style: AppText.body(12, color: AppColors.mute),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
