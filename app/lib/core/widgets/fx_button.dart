import 'package:flutter/material.dart';

import '../icons/app_icon.dart';
import '../theme/app_colors.dart';
import '../theme/app_text.dart';

enum FxButtonStyle { primary, dark, ghost, ok }

/// Bouton FixIt : primary = jaune, dark = noir, ghost = blanc avec bord, ok = vert.
class FxButton extends StatelessWidget {
  const FxButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.style = FxButtonStyle.primary,
    this.icon,
    this.trailingIcon,
    this.small = false,
    this.expand = false,
    this.loading = false,
    this.height,
  });

  final String label;
  final VoidCallback? onPressed;
  final FxButtonStyle style;
  final String? icon;
  final String? trailingIcon;
  final bool small;
  final bool expand;
  final bool loading;
  final double? height;

  @override
  Widget build(BuildContext context) {
    final (bg, fg, border) = switch (style) {
      FxButtonStyle.primary => (AppColors.brand, AppColors.ink, null),
      FxButtonStyle.dark => (AppColors.ink, Colors.white, null),
      FxButtonStyle.ghost => (Colors.white, AppColors.ink, AppColors.line),
      FxButtonStyle.ok => (AppColors.ok, Colors.white, null),
    };
    final height = this.height ?? (small ? 38.0 : 52.0);
    final radius = BorderRadius.circular(small ? 12 : 16);
    final enabled = onPressed != null && !loading;
    final content = Row(
      mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (loading)
          SizedBox(
            width: 18,
            height: 18,
            child: CircularProgressIndicator(strokeWidth: 2.4, color: fg),
          )
        else ...[
          if (icon != null) ...[
            AppIcon(icon!, size: small ? 15 : 20, color: fg),
            const SizedBox(width: 8),
          ],
          Flexible(
            child: Text(
              label,
              overflow: TextOverflow.ellipsis,
              style: AppText.body(
                small ? 13.5 : 15.5,
                weight: FontWeight.w700,
                color: fg,
              ),
            ),
          ),
          if (trailingIcon != null) ...[
            const SizedBox(width: 8),
            AppIcon(trailingIcon!, size: small ? 15 : 20, color: fg),
          ],
        ],
      ],
    );
    return Opacity(
      opacity: onPressed == null ? 0.5 : 1,
      child: Material(
        color: bg,
        borderRadius: radius,
        child: Ink(
          decoration: BoxDecoration(
            borderRadius: radius,
            border: border == null
                ? null
                : Border.all(color: border, width: 1.5),
            boxShadow: style == FxButtonStyle.ghost
                ? null
                : [
                    BoxShadow(
                      color: bg.withValues(alpha: 0.28),
                      blurRadius: 16,
                      offset: const Offset(0, 8),
                    ),
                  ],
          ),
          child: InkWell(
            borderRadius: radius,
            onTap: enabled ? onPressed : null,
            child: Container(
              height: height,
              padding: EdgeInsets.symmetric(horizontal: small ? 14 : 22),
              constraints: BoxConstraints(
                minWidth: expand ? double.infinity : 0,
              ),
              alignment: Alignment.center,
              child: content,
            ),
          ),
        ),
      ),
    );
  }
}

/// Bouton carré avec une icône (retour, cloche, menu...).
class FxIconButton extends StatelessWidget {
  const FxIconButton({
    super.key,
    required this.icon,
    required this.onPressed,
    required this.tooltip,
    this.dark = false,
    this.bare = false,
    this.size = 42,
    this.showDot = false,
  });

  final String icon;
  final VoidCallback onPressed;
  final String tooltip;
  final bool dark;

  /// true = sans fond ni bord (cloche et menu des en-têtes).
  final bool bare;
  final double size;
  final bool showDot;

  @override
  Widget build(BuildContext context) {
    final Color bg = dark
        ? AppColors.ink
        : (bare ? Colors.transparent : Colors.white);
    final Color fg = dark ? AppColors.brand : AppColors.ink;
    return Semantics(
      button: true,
      label: tooltip,
      child: Tooltip(
        message: tooltip,
        child: Material(
          color: bg,
          borderRadius: BorderRadius.circular(size * 0.33),
          child: InkWell(
            borderRadius: BorderRadius.circular(size * 0.33),
            onTap: onPressed,
            child: Container(
              width: size,
              height: size,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(size * 0.33),
                border: (bare || dark)
                    ? null
                    : Border.all(color: AppColors.line),
              ),
              child: Stack(
                alignment: Alignment.center,
                children: [
                  AppIcon(icon, size: size * 0.48, color: fg),
                  if (showDot)
                    Positioned(
                      top: size * 0.2,
                      right: size * 0.22,
                      child: Container(
                        width: 9,
                        height: 9,
                        decoration: BoxDecoration(
                          color: AppColors.brand,
                          shape: BoxShape.circle,
                          border: Border.all(color: AppColors.bg, width: 2),
                        ),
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
