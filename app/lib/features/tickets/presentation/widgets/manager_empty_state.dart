import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text.dart';

/// Illustration discrète pour une liste de gestion vide.
class ManagerEmptyState extends StatelessWidget {
  const ManagerEmptyState({
    super.key,
    this.title = 'Aucun résultat',
    this.icon = LucideIcons.clipboardList,
  });

  final String title;
  final IconData icon;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 38),
    child: Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 58,
            height: 58,
            decoration: BoxDecoration(
              color: const Color(0xFFFFF5D3),
              borderRadius: BorderRadius.circular(18),
            ),
            child: Icon(icon, size: 27, color: const Color(0xFFC9A526)),
          ),
          const SizedBox(height: 12),
          Text(
            title,
            style: AppText.body(
              13,
              weight: FontWeight.w600,
              color: AppColors.ink2,
            ),
          ),
        ],
      ),
    ),
  );
}
