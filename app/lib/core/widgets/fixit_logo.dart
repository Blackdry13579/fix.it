import 'package:flutter/material.dart';

import '../icons/app_icon.dart';
import '../theme/app_colors.dart';
import '../theme/app_text.dart';

/// Logo FixIt : carré jaune avec la clé, puis le mot « FixIt ».
class FixitLogo extends StatelessWidget {
  const FixitLogo({super.key, this.size = 22, this.light = false});

  final double size;

  /// true = texte blanc (sur fond noir).
  final bool light;

  @override
  Widget build(BuildContext context) {
    final box = size * 1.64;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: box,
          height: box,
          decoration: BoxDecoration(
            color: AppColors.brand,
            borderRadius: BorderRadius.circular(box * 0.3),
          ),
          alignment: Alignment.center,
          child: AppIcon('wrench', size: box * 0.55, color: AppColors.ink),
        ),
        SizedBox(width: size * 0.45),
        Text.rich(
          const TextSpan(
            children: [
              TextSpan(text: 'Fix'),
              TextSpan(
                text: 'It',
                style: TextStyle(color: AppColors.brand),
              ),
            ],
          ),
          style: AppText.display(
            size,
            weight: FontWeight.w800,
            color: light ? Colors.white : AppColors.ink,
          ),
        ),
      ],
    );
  }
}
