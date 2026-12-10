import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text.dart';
import '../../../../core/utils/format.dart';
import '../../../../core/widgets/fx_button.dart';
import '../../../../core/widgets/success_burst.dart';
import '../bloc/auth_bloc.dart';

/// « Compte créé » : s'affiche une fois après l'inscription. Le routeur envoie ensuite vers /home.
class WelcomeDonePage extends StatelessWidget {
  const WelcomeDonePage({super.key});

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AuthBloc>().state;
    final name = s is AuthLoggedIn ? firstName(s.user.name) : '';
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 28),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const SuccessBurst(),
                  const SizedBox(height: 18),
                  Text(
                    'Compte créé',
                    style: AppText.display(24, weight: FontWeight.w800),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'Bienvenue sur FixIt, $name. Vous pouvez signaler votre première panne.',
                    textAlign: TextAlign.center,
                    style: AppText.body(
                      14.5,
                      color: AppColors.ink2,
                      height: 1.45,
                    ),
                  ),
                  const SizedBox(height: 26),
                  FxButton(
                    label: 'Découvrir l’app',
                    trailingIcon: 'arrowr',
                    expand: true,
                    onPressed: () => context.read<AuthBloc>().add(
                      const AuthWelcomeDismissed(),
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
