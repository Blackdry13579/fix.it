import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_text.dart';

/// Mini-plan du campus (fait à la main, comme dans la maquette).
/// Le lieu choisi est en jaune clair et l'épingle noire pointe dessus.
class CampusMap extends StatefulWidget {
  const CampusMap({super.key, required this.place, this.pulse = true});

  final String? place;
  final bool pulse;

  @override
  State<CampusMap> createState() => _CampusMapState();
}

class _CampusMapState extends State<CampusMap>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1600),
  )..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Carte du campus',
      image: true,
      child: AspectRatio(
        aspectRatio: 340 / 170,
        child: AnimatedBuilder(
          animation: _c,
          builder: (context, _) => CustomPaint(
            painter: _MapPainter(widget.place, widget.pulse ? _c.value : null),
          ),
        ),
      ),
    );
  }
}

class _Block {
  const _Block(this.name, this.x, this.y, this.w, this.h);

  final String name;
  final double x, y, w, h;
}

class _MapPainter extends CustomPainter {
  _MapPainter(this.place, this.pulse);

  final String? place;
  final double? pulse;

  static const _blocks = [
    _Block('Bloc A', 30, 28, 80, 44),
    _Block('Bloc B', 210, 24, 84, 42),
    _Block('Bibliothèque', 118, 98, 84, 36),
    _Block('Résidence', 22, 114, 70, 40),
    _Block('Restaurant U', 246, 108, 70, 38),
  ];

  static const _pins = {
    'Bloc A': Offset(100, 44),
    'Bloc B': Offset(282, 38),
    'Bibliothèque': Offset(194, 116),
    'Résidence': Offset(80, 128),
    'Restaurant U': Offset(308, 122),
  };

  @override
  void paint(Canvas canvas, Size size) {
    final k = size.width / 340;
    canvas.save();
    canvas.scale(k);
    canvas.drawRect(
      const Rect.fromLTWH(0, 0, 340, 170),
      Paint()..color = const Color(0xFFECECE6),
    );

    final road = Paint()
      ..color = Colors.white
      ..strokeWidth = 12;
    canvas.drawLine(const Offset(0, 84), const Offset(340, 84), road);
    canvas.drawLine(const Offset(160, 0), const Offset(160, 170), road);
    canvas.drawLine(const Offset(0, 150), const Offset(340, 150), road);

    for (final b in _blocks) {
      final on = b.name == place;
      final r = RRect.fromRectAndRadius(
        Rect.fromLTWH(b.x, b.y, b.w, b.h),
        const Radius.circular(8),
      );
      canvas.drawRRect(
        r,
        Paint()..color = on ? AppColors.brandSoft : Colors.white,
      );
      canvas.drawRRect(
        r,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1
          ..color = on ? AppColors.ink : const Color(0xFFD8D8D0),
      );
      final tp = TextPainter(
        text: TextSpan(
          text: b.name,
          style: AppText.body(
            9.5,
            weight: FontWeight.w700,
            color: AppColors.ink2,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(
        canvas,
        Offset(b.x + b.w / 2 - tp.width / 2, b.y + b.h / 2 - tp.height / 2),
      );
    }

    final p = _pins[place] ?? const Offset(170, 96);
    if (pulse != null) {
      final t = pulse!;
      canvas.drawCircle(
        Offset(p.dx, p.dy - 8),
        8 + 20 * t,
        Paint()..color = AppColors.brand.withValues(alpha: 0.55 * (1 - t)),
      );
    }
    final pin = Path()
      ..moveTo(p.dx, p.dy)
      ..relativeLineTo(-9, -12)
      ..arcToPoint(
        Offset(p.dx + 9, p.dy - 12),
        radius: const Radius.circular(11),
        largeArc: true,
        clockwise: true,
      )
      ..close();
    canvas.drawPath(pin, Paint()..color = AppColors.ink);
    canvas.drawCircle(
      Offset(p.dx, p.dy - 16),
      4.5,
      Paint()..color = AppColors.brand,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _MapPainter old) =>
      old.place != place || old.pulse != pulse;
}
