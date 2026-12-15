import 'package:flutter/material.dart';

/// Seuils d'adaptation. Même logique pour toute l'app.
///  - téléphone : moins de 700 px, barre du bas
///  - tablette  : 700 à 1199 px, rail replié (icônes seules)
///  - ordinateur: 1200 px et plus, rail étendu (icônes + libellés)
abstract final class Breakpoints {
  /// Bascule barre du bas → navigation latérale.
  static const double rail = 700;

  /// Ancien nom conservé pour les appelants existants.
  static const double tablet = rail;

  /// Bascule rail replié → rail étendu.
  static const double extendedRail = 1200;

  /// Ancien nom conservé pour les appelants existants.
  static const double desktop = extendedRail;

  /// Largeur maximale des écrans d'authentification.
  static const double authMax = 480;

  /// Largeur maximale des pages « formulaire » et « détail ».
  static const double pageMax = 720;

  /// Largeur maximale du contenu des listes et tableaux de bord.
  static const double contentMax = 1200;

  /// Largeur maximale d'une carte dans une grille.
  static const double cardMax = 380;

  /// Largeur du rail replié.
  static const double railCollapsed = 72;

  /// Largeur du rail étendu.
  static const double railExtended = 256;

  /// Marges latérales des pages.
  static const double phoneMargin = 20;
  static const double tabletMargin = 24;
  static const double desktopMargin = 32;
}

/// Largeur réellement disponible pour le contenu, fournie par le cadre
/// (`ResponsiveScaffold`) une fois la navigation latérale retirée.
class LayoutMetrics extends InheritedWidget {
  const LayoutMetrics({
    super.key,
    required this.availableWidth,
    required super.child,
  });

  final double availableWidth;

  static double? maybeOf(BuildContext context) => context
      .dependOnInheritedWidgetOfExactType<LayoutMetrics>()
      ?.availableWidth;

  @override
  bool updateShouldNotify(LayoutMetrics oldWidget) =>
      oldWidget.availableWidth != availableWidth;
}

extension ResponsiveContext on BuildContext {
  /// Largeur de la fenêtre : sert aux décisions de navigation.
  double get screenWidth => MediaQuery.sizeOf(this).width;

  /// Largeur disponible pour le contenu : sert aux grilles et aux marges.
  double get contentWidth => LayoutMetrics.maybeOf(this) ?? screenWidth;

  /// Téléphone : moins de 700 px, navigation basse, une colonne.
  bool get isPhone => !isWide;

  /// Tablette ou plus : navigation latérale.
  bool get isWide => screenWidth >= Breakpoints.rail;

  /// Tablette : de 700 à 1199 px, rail replié.
  bool get isTablet => isWide && !isDesktop;

  /// Ordinateur : 1200 px et plus, rail étendu.
  bool get isDesktop => screenWidth >= Breakpoints.extendedRail;

  /// Nombre de colonnes d'une grille.
  ///
  /// Il suit le palier de navigation (téléphone/tablette/ordinateur) et non la
  /// seule largeur du panneau : à 1200 px le rail étendu mange 256 px, mais une
  /// grille doit rester sur trois colonnes plutôt que repasser à deux colonnes
  /// trop larges.
  int get gridColumns => columnsForWidth(screenWidth);

  /// Colonnes des listes denses (signalements, interventions, historique) :
  /// une seule sur téléphone, deux dès qu'il y a de la place.
  int get listColumns => isPhone ? 1 : 2;

  /// Marge latérale d'une page selon la taille de la fenêtre.
  double get pageMargin {
    if (screenWidth >= Breakpoints.extendedRail) {
      return Breakpoints.desktopMargin;
    }
    if (screenWidth >= Breakpoints.rail) return Breakpoints.tabletMargin;
    return Breakpoints.phoneMargin;
  }
}

/// Nombre de colonnes pour une largeur disponible donnée.
int columnsForWidth(double width) {
  if (width >= Breakpoints.extendedRail) return 3;
  if (width >= Breakpoints.rail) return 2;
  return 1;
}

/// Marge gauche/droite d'un contenu centré.
///
/// [availableWidth] est la largeur du panneau de contenu (rail exclu). Par
/// défaut on prend celle fournie par [LayoutMetrics], sinon la fenêtre.
double pageGutter(
  BuildContext context, {
  double max = Breakpoints.contentMax,
  double? availableWidth,
}) {
  final width = availableWidth ?? context.contentWidth;
  final side = (width - max) / 2;
  return (side > 0 ? side : 0) + context.pageMargin;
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

/// Grille fluide : le nombre de colonnes découle de la largeur disponible,
/// avec une largeur de carte bornée.
SliverGridDelegate autoGridDelegate({
  required double mainAxisExtent,
  double maxCrossAxisExtent = Breakpoints.cardMax,
  double spacing = 12,
}) => SliverGridDelegateWithMaxCrossAxisExtent(
  maxCrossAxisExtent: maxCrossAxisExtent,
  mainAxisExtent: mainAxisExtent,
  mainAxisSpacing: spacing,
  crossAxisSpacing: spacing,
);
