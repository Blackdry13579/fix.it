import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import 'generated_art.dart';

/// Illustration d'une catégorie de panne (fond noir, détails jaunes).
class CategoryArt extends StatelessWidget {
  const CategoryArt(
    this.art, {
    super.key,
    this.width,
    this.height,
    this.radius = 14,
  });

  final String art;
  final double? width;
  final double? height;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final svg = kCategoryArt[art] ?? kCategoryArt['generic']!;
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: SizedBox(
        width: width,
        height: height,
        child: SvgPicture.string(svg, fit: BoxFit.cover),
      ),
    );
  }
}
