import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// Bande de chantier jaune et noire (le motif de la marque).
class HazardStripe extends StatelessWidget {
  const HazardStripe({super.key, this.height = 12, this.stripe = 10});

  final double height;
  final double stripe;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: height,
      width: double.infinity,
      child: CustomPaint(painter: _HazardPainter(stripe)),
    );
  }
}

class _HazardPainter extends CustomPainter {
  _HazardPainter(this.stripe);

  final double stripe;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = AppColors.ink);
    final paint = Paint()..color = AppColors.brand;
    final h = size.height;
    for (double x = -h; x < size.width + h; x += stripe * 2) {
      final path = Path()
        ..moveTo(x, h)
        ..lineTo(x + stripe, h)
        ..lineTo(x + stripe + h, 0)
        ..lineTo(x + h, 0)
        ..close();
      canvas.drawPath(path, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _HazardPainter oldDelegate) =>
      oldDelegate.stripe != stripe;
}
