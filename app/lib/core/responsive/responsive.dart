import 'package:flutter/material.dart';

/// Seuils d'adaptation. Même logique pour toute l'app.
///  - téléphone : moins de 700 px, barre du bas
///  - tablette  : 700 à 1100 px, barre latérale, listes sur 2 colonnes
///  - ordinateur: 1100 px et plus, barre latérale, listes sur 3 colonnes
abstract final class Breakpoints {
  static const double tablet = 700;
  static const double desktop = 1100;

  /// Largeur maximale du contenu des listes.
  static const double contentMax = 1100;

  /// Largeur maximale des pages « formulaire » et « détail ».
  static const double pageMax = 640;
}

extension ResponsiveContext on BuildContext {
  double get screenWidth => MediaQuery.sizeOf(this).width;

  /// Téléphone : moins de 700 px, navigation basse, une colonne.
  bool get isPhone => !isWide;

  /// Tablette ou plus : navigation latérale.
  bool get isWide => screenWidth >= Breakpoints.tablet;

  /// Tablette : entre 700 px et 1100 px, deux colonnes.
  bool get isTablet => isWide && !isDesktop;

  /// Ordinateur : 1100 px et plus, trois colonnes.
  bool get isDesktop => screenWidth >= Breakpoints.desktop;

  /// Nombre de colonnes pour une liste qui occupe toute la largeur de l'écran.
  int get gridColumns => columnsForWidth(screenWidth);
}

/// Nombre de colonnes pour une largeur disponible donnée.
/// On l'utilise avec `LayoutBuilder` quand un bloc est plus étroit que l'écran.
int columnsForWidth(double width) {
  if (width >= Breakpoints.desktop) return 3;
  if (width >= Breakpoints.tablet) return 2;
  return 1;
}

/// Marge gauche/droite : 20 px sur téléphone, plus grande quand le contenu est centré.
double pageGutter(BuildContext context, {double max = Breakpoints.contentMax}) {
  final width = MediaQuery.sizeOf(context).width;
  final side = (width - max) / 2;
  return (side > 0 ? side : 0) + 20;
}

/// Centre son contenu et limite sa largeur (formulaires, détails, fenêtres).
class ResponsiveBody extends StatelessWidget {
  const ResponsiveBody({
    super.key,
    required this.child,
    this.maxWidth = Breakpoints.pageMax,
  });

  final Widget child;
  final double maxWidth;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: child,
      ),
    );
  }
}

/// Grille de cartes dont le nombre de colonnes est choisi explicitement.
SliverGridDelegate gridDelegate({
  required int columns,
  required double mainAxisExtent,
  double spacing = 12,
}) => SliverGridDelegateWithFixedCrossAxisCount(
  crossAxisCount: columns < 1 ? 1 : columns,
  mainAxisExtent: mainAxisExtent,
  mainAxisSpacing: spacing,
  crossAxisSpacing: spacing,
);
