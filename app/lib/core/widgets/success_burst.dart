import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../icons/app_icon.dart';
import '../theme/app_colors.dart';

/// Grosse coche noire et jaune avec des petits traits qui éclatent autour.
class SuccessBurst extends StatelessWidget {
  const SuccessBurst({super.key});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 150,
      height: 150,
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: 1),
        duration: const Duration(milliseconds: 900),
        curve: Curves.easeOutCubic,
        builder: (context, t, _) {
          final pop = Curves.elasticOut.transform(t.clamp(0.0, 1.0));
          return Stack(
            alignment: Alignment.center,
            children: [
              for (var i = 0; i < 12; i++)
                Transform.translate(
                  offset: Offset.fromDirection(i * math.pi / 6, 46 + 28 * t),
                  child: Opacity(
                    opacity: (1 - t).clamp(0.0, 1.0),
                    child: Transform.rotate(
                      angle: i * math.pi / 6,
                      child: Container(
                        width: 12,
                        height: 4,
                        decoration: BoxDecoration(
                          color: AppColors.brand,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                  ),
                ),
              Transform.scale(
                scale: pop,
                child: Container(
                  width: 104,
                  height: 104,
                  decoration: const BoxDecoration(
                    color: AppColors.ink,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(color: Color(0x59FFC400), spreadRadius: 14),
                      BoxShadow(color: Color(0x26FFC400), spreadRadius: 30),
                    ],
                  ),
                  child: const Center(
                    child: AppIcon(
                      'check',
                      size: 50,
                      color: AppColors.brand,
                      strokeWidth: 3,
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
