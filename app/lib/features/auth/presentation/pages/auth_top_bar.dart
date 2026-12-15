import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../../core/responsive/responsive.dart';
import '../../../../core/theme/app_colors.dart';
import '../bloc/auth_bloc.dart';
import '../widgets/auth_brand_panel.dart';

class AuthTopBar extends StatelessWidget {
  const AuthTopBar({
    super.key,
    this.fallback = '/onboarding',
    this.enabled = true,
  });

  final String fallback;
  final bool enabled;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      IconButton(
        tooltip: 'Retour',
        onPressed: !enabled
            ? null
            : () => context.canPop() ? context.pop() : context.go(fallback),
        icon: Container(
          width: 31,
          height: 31,
          decoration: BoxDecoration(
            color: AppColors.brand,
            borderRadius: BorderRadius.circular(8),
          ),
          child: const Icon(
            Icons.chevron_left_rounded,
            size: 22,
            color: AppColors.ink,
          ),
        ),
        padding: EdgeInsets.zero,
        alignment: Alignment.centerLeft,
        constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
      ),
    ],
  );
}

class AuthPageBody extends StatelessWidget {
  const AuthPageBody({super.key, required this.children, required this.footer});
  final List<Widget> children;
  final Widget footer;

  @override
  Widget build(BuildContext context) {
    if (!context.isDesktop) return _form(fill: true);
    return Row(
      key: const ValueKey('auth-desktop-split'),
      children: [
        const Expanded(child: AuthBrandPanel()),
        Expanded(
          child: ColoredBox(color: Colors.white, child: _form(fill: false)),
        ),
      ],
    );
  }

  /// [fill] = true sur téléphone/tablette : le pied est poussé en bas.
  /// Sur ordinateur, le bloc est centré verticalement dans sa moitié.
  Widget _form({required bool fill}) => Center(
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 420),
      child: LayoutBuilder(
        builder: (context, constraints) => SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(28, 6, 28, 14),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              minHeight: fill
                  ? (constraints.maxHeight - 20).clamp(0, double.infinity)
                  : 0,
            ),
            child: IntrinsicHeight(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisSize: fill ? MainAxisSize.max : MainAxisSize.min,
                children: [
                  ...children,
                  if (fill) const Spacer() else const SizedBox(height: 28),
                  const SizedBox(height: 28),
                  footer,
                ],
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

class AuthSocialOptions extends StatelessWidget {
  const AuthSocialOptions({
    super.key,
    this.enabled = true,
    this.signUp = false,
  });

  final bool enabled;
  final bool signUp;

  Future<void> _start(BuildContext context, String provider) async {
    final accepted = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Continuer avec votre compte'),
        content: const Text(
          'Si vous utilisez FixIt pour la première fois, un compte demandeur sera créé. En continuant, vous acceptez les conditions d’utilisation.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Annuler'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Accepter et continuer'),
          ),
        ],
      ),
    );
    if (accepted == true && context.mounted) {
      context.read<AuthBloc>().add(
        AuthSocialLoginRequested(provider: provider, acceptedTerms: true),
      );
    }
  }

  @override
  Widget build(BuildContext context) => Column(
    children: [
      Row(
        children: [
          const Expanded(child: Divider(color: Color(0xFFEAEAEA))),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10),
            child: Text(
              signUp ? 'Or sign up with' : 'Or sign in with',
              style: GoogleFonts.poppins(
                fontSize: 13,
                color: const Color(0xFFB1B1B1),
              ),
            ),
          ),
          const Expanded(child: Divider(color: Color(0xFFEAEAEA))),
        ],
      ),
      const SizedBox(height: 14),
      Row(
        children: [
          Expanded(
            child: _SocialOption(
              label: 'Google',
              onPressed: enabled ? () => _start(context, 'google') : null,
              icon: Image.asset(
                'assets/icons/google.png',
                width: 17,
                height: 17,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: _SocialOption(
              label: 'Apple',
              onPressed: enabled ? () => _start(context, 'apple') : null,
              icon: const Icon(Icons.apple, size: 20, color: Colors.black),
            ),
          ),
        ],
      ),
    ],
  );
}

class _SocialOption extends StatelessWidget {
  const _SocialOption({
    required this.label,
    required this.icon,
    required this.onPressed,
  });
  final String label;
  final Widget icon;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    enabled: onPressed != null,
    label: 'Continuer avec $label',
    child: InkWell(
      borderRadius: BorderRadius.circular(9),
      onTap: onPressed,
      hoverColor: AppColors.ink.withValues(alpha: 0.035),
      splashColor: AppColors.ink.withValues(alpha: 0.025),
      highlightColor: Colors.transparent,
      child: Container(
        height: 38,
        decoration: BoxDecoration(
          border: Border.all(color: const Color(0xFFE6E6E6)),
          borderRadius: BorderRadius.circular(9),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            icon,
            const SizedBox(width: 8),
            Text(
              label,
              style: GoogleFonts.poppins(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: AppColors.ink,
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class AuthPrimaryButton extends StatelessWidget {
  const AuthPrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.loading = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool loading;

  @override
  Widget build(BuildContext context) => Material(
    color: const Color(0xFFFFC400),
    borderRadius: BorderRadius.circular(7),
    child: InkWell(
      borderRadius: BorderRadius.circular(7),
      onTap: loading ? null : onPressed,
      hoverColor: const Color(0xFFFFD966).withValues(alpha: 0.28),
      splashColor: const Color(0xFFFFE59A).withValues(alpha: 0.18),
      highlightColor: Colors.transparent,
      child: Ink(
        height: 42,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(7),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFFFFC400).withValues(alpha: .22),
              blurRadius: 12,
              offset: const Offset(0, 5),
            ),
          ],
        ),
        child: Center(
          child: loading
              ? const SizedBox(
                  width: 17,
                  height: 17,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.black,
                  ),
                )
              : Text(
                  label,
                  style: GoogleFonts.poppins(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: Colors.black,
                  ),
                ),
        ),
      ),
    ),
  );
}
