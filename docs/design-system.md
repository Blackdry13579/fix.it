# Design system

Reprend la maquette HTML (`html_mockup/`) à l'identique.

## Couleurs
Définies dans `core/theme/app_colors.dart`.
- **brand** : jaune FixIt (boutons principaux, éléments actifs) ; **brandSoft** / **brandBorder** : fond et bord clairs associés
- **ink** : noir (textes, boutons sombres) ; **ink2** : gris foncé ; **mute** : gris
- **line** : gris des bordures ; **trackGrey** : fond des barres
- **ok** : vert (clôturé, succès) ; couleurs d'état : Nouveau, Affecté, En cours, Clôturé (`StatusPill`)
- Fond général : blanc cassé

## Textes
Polices via `google_fonts` : **Sora** (titres, `AppText.display`) et **DM Sans** (texte, `AppText.body`).

## Formes
Cartes arrondies (16–20), boutons arrondis, ombres légères. Rayures « danger » (jaune/noir) en décor.

## Composants (`core/widgets/`)
`FxButton` (primary, dark, ghost, ok) · `FxIconButton` · `FxField` · `FxChip` / `FxChipWrap` / `FxSegmented` · `showFxSheet` · `showFxDialog` / `confirmDialog` / `showInfoDialog` · `showToast` · `EmptyState` / `ErrorState` / `SkeletonCard` · `FxAvatar` · `CampusMap` · `SuccessBurst` · `Shake` · `AppHeader`, `FxTopBar`, `SectionHeader`, `HeroCard`, `Kpi`, `MenuRow`, `ActionBar`, `PageColumn`.

## Icônes et illustrations
46 icônes SVG (`AppIcon('nom')`) et illustrations par catégorie (`CategoryArt`), silhouette du campus, 3 images de présentation (`flutter_svg`).

## Adaptation aux écrans (`core/responsive/`)
- Téléphone : moins de 700 px ; tablette : 700 à 1100 px ; large : plus de 1100 px.
- `ResponsiveBody` / `PageColumn` : contenu centré, largeur maximale, marges `pageGutter`.
- Listes de cartes : grille à largeur maximale 520 px par carte.
- Navigation : barre en bas (téléphone), rail latéral (large).

## Accessibilité
Libellés (`Semantics`) sur les boutons et champs, zones de toucher d'au moins 44 px, contrastes élevés (texte noir sur jaune).
