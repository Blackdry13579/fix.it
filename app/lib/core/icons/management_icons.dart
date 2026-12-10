import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

/// Trois traits arrondis et deux points, d'après la référence du menu.
class FixitMenuIcon extends StatelessWidget {
  const FixitMenuIcon({
    super.key,
    this.size = 24,
    this.color = const Color(0xFF111111),
  });
  final double size;
  final Color color;
  @override
  Widget build(BuildContext context) => SvgPicture.string(
    '''<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 28 28"><g fill="none" stroke="#111" stroke-width="2.3" stroke-linecap="round"><path d="M3 6h16"/><path d="M3 14h22"/><path d="M8 22h17"/></g><g fill="#111"><circle cx="24.4" cy="6" r="1.3"/><circle cx="3.4" cy="22" r="1.3"/></g></svg>''',
    width: size,
    height: size,
    colorFilter: ColorFilter.mode(color, BlendMode.srcIn),
  );
}

/// Entonnoir plein et trois traits arrondis, d'après la référence du filtre.
class FixitFilterIcon extends StatelessWidget {
  const FixitFilterIcon({
    super.key,
    this.size = 24,
    this.color = const Color(0xFF111111),
  });
  final double size;
  final Color color;
  @override
  Widget build(BuildContext context) => SvgPicture.string(
    '''<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 28 28"><path fill="#111" d="M2 4h15.2a1 1 0 0 1 .75 1.66L12.2 12v9.2a1 1 0 0 1-1.52.85l-3.4-2.1a1 1 0 0 1-.48-.85V12L1.25 5.66A1 1 0 0 1 2 4z"/><path d="M21 4.7h5M18 12.5h8M18 20.3h8" fill="none" stroke="#111" stroke-width="2.4" stroke-linecap="round"/></svg>''',
    width: size,
    height: size,
    colorFilter: ColorFilter.mode(color, BlendMode.srcIn),
  );
}
