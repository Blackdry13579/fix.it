import 'package:flutter/material.dart';

import '../icons/app_icon.dart';
import '../theme/app_colors.dart';
import '../theme/app_text.dart';
import 'fx_button.dart';

/// Écran « rien à montrer » : grosse bulle jaune avec une coche.
class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.title,
    required this.text,
    this.action,
    this.icon = 'check',
    this.bubbleColor = AppColors.brand,
  });

  final String title;
  final String text;
  final Widget? action;
  final String icon;
  final Color bubbleColor;

  @override
  Widget build(BuildContext context) => _StateBox(
    bubble: bubbleColor,
    iconColor: AppColors.ink,
    icon: icon,
    title: title,
    text: text,
    action: action,
  );
}

/// Écran « pas de connexion » avec un bouton Réessayer.
class ErrorState extends StatelessWidget {
  const ErrorState({
    super.key,
    required this.onRetry,
    this.text =
        'Impossible de charger la liste. Vérifiez internet puis réessayez.',
    this.title = 'Pas de connexion',
    this.retryLabel = 'Réessayer',
  });

  final VoidCallback onRetry;
  final String text;
  final String title;
  final String retryLabel;

  @override
  Widget build(BuildContext context) => _StateBox(
    bubble: const Color(0xFFFDE8E9),
    iconColor: AppColors.error,
    icon: 'cloud',
    title: title,
    text: text,
    action: FxButton(
      label: retryLabel,
      icon: 'refresh',
      small: true,
      onPressed: onRetry,
    ),
  );
}

class _StateBox extends StatelessWidget {
  const _StateBox({
    required this.bubble,
    required this.iconColor,
    required this.icon,
    required this.title,
    required this.text,
    this.action,
  });

  final Color bubble;
  final Color iconColor;
  final String icon;
  final String title;
  final String text;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 30, vertical: 34),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 92,
              height: 92,
              decoration: BoxDecoration(color: bubble, shape: BoxShape.circle),
              child: Center(child: AppIcon(icon, size: 38, color: iconColor)),
            ),
            const SizedBox(height: 14),
            Text(
              title,
              textAlign: TextAlign.center,
              style: AppText.display(17),
            ),
            const SizedBox(height: 8),
            Text(
              text,
              textAlign: TextAlign.center,
              style: AppText.body(14, color: AppColors.ink2, height: 1.4),
            ),
            if (action != null) ...[const SizedBox(height: 14), action!],
          ],
        ),
      ),
    );
  }
}

/// Rectangle gris qui pulse pendant le chargement.
class SkeletonBox extends StatefulWidget {
  const SkeletonBox({super.key, this.width, this.height = 14, this.radius = 8});

  final double? width;
  final double height;
  final double radius;

  @override
  State<SkeletonBox> createState() => _SkeletonBoxState();
}

class _SkeletonBoxState extends State<SkeletonBox>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _c,
      builder: (context, _) => Container(
        width: widget.width,
        height: widget.height,
        decoration: BoxDecoration(
          color: Color.lerp(
            AppColors.skeleton,
            const Color(0xFFF2F2EC),
            _c.value,
          ),
          borderRadius: BorderRadius.circular(widget.radius),
        ),
      ),
    );
  }
}

/// Fausse carte de panne pendant le chargement.
class SkeletonCard extends StatelessWidget {
  const SkeletonCard({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 118,
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.line),
      ),
      child: const Row(
        children: [
          SkeletonBox(width: 88, height: 96, radius: 14),
          SizedBox(width: 12),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SkeletonBox(width: 90, height: 12),
                SizedBox(height: 8),
                SkeletonBox(height: 16),
                SizedBox(height: 8),
                SkeletonBox(width: 140, height: 12),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
