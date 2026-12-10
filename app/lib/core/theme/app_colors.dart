import 'package:flutter/material.dart';

/// Palette FixIt : jaune de chantier, noir et blanc.
/// Rouge = urgence, erreur, blocage. Vert = « Clôturé » uniquement.
abstract final class AppColors {
  static const ink = Color(0xFF0B0B0C);
  static const ink2 = Color(0xFF4A4A46);
  static const mute = Color(0xFF8C8C86);
  static const line = Color(0xFFE7E7E1);
  static const bg = Color(0xFFFFFFFF);
  static const card = Color(0xFFFFFFFF);
  static const brand = Color(0xFFFFC400);
  static const brandSoft = Color(0xFFFFF3C4);
  static const brandBorder = Color(0xFFF0D880);
  static const ok = Color(0xFF1E9E62);
  static const bad = Color(0xFFD93636);
  static const error = Color(0xCCFA2100);
  static const errorBorder = Color(0x88DCA5A5);
  static const errorBackground = Color(0xFFFFFAFA);
  static const badSoft = Color(0xFFFFF7F7);
  static const badBorder = Color(0xFFF2B8B8);
  static const grey = Color(0xFF6B6B66);
  static const trackGrey = Color(0xFFDEDED7);
  static const skeleton = Color(0xFFE8E8E2);
}
