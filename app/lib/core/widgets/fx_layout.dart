import 'package:flutter/material.dart';

import '../icons/app_icon.dart';
import '../responsive/responsive.dart';
import '../theme/app_colors.dart';
import '../theme/app_text.dart';
import 'fx_button.dart';
import 'fixit_logo.dart';

/// En-tête avec le logo FixIt à gauche et des actions à droite (cloche, menu).
class AppHeader extends StatelessWidget {
  const AppHeader({super.key, this.actions = const []});

  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 8, bottom: 6),
      child: Row(
        children: [
          const Expanded(
            child: Align(
              alignment: Alignment.centerLeft,
              child: FixitLogo(size: 22),
            ),
          ),
          ...actions,
        ],
      ),
    );
  }
}

/// En-tête avec un grand titre (Activité, Signalements, Profil, Interventions...).
class TitleHeader extends StatelessWidget {
  const TitleHeader(
    this.title, {
    super.key,
    this.actions = const [],
    this.titleColor,
    this.titleSize = 22,
    this.titleWeight = FontWeight.w800,
    this.titleLetterSpacing = -0.4,
  });

  final String title;
  final List<Widget> actions;
  final Color? titleColor;
  final double titleSize;
  final FontWeight titleWeight;
  final double titleLetterSpacing;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 8, bottom: 6),
      child: Row(
        children: [
          Expanded(
            child: Text(
              title,
              style: AppText.display(
                titleSize,
                weight: titleWeight,
                letterSpacing: titleLetterSpacing,
                color: titleColor ?? AppColors.ink,
              ),
            ),
          ),
          ...actions,
        ],
      ),
    );
  }
}

/// Barre du haut des pages secondaires : retour, titre, action à droite.
class FxTopBar extends StatelessWidget {
  const FxTopBar({super.key, required this.title, this.right, this.onBack});

  final String title;
  final Widget? right;
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          FxIconButton(
            icon: 'cl',
            tooltip: 'Retour',
            onPressed: onBack ?? () => Navigator.of(context).maybePop(),
          ),
          Expanded(
            child: Text(
              title,
              textAlign: TextAlign.center,
              overflow: TextOverflow.ellipsis,
              style: AppText.display(16),
            ),
          ),
          right ?? const SizedBox(width: 42),
        ],
      ),
    );
  }
}

/// Titre de section avec un petit texte gris à droite.
class SectionHeader extends StatelessWidget {
  const SectionHeader(this.title, {super.key, this.hint});

  final String title;
  final String? hint;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 18, bottom: 10),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Flexible(child: Text(title, style: AppText.display(15))),
          if (hint != null)
            Flexible(
              child: Text(
                hint!,
                textAlign: TextAlign.end,
                style: AppText.body(
                  12,
                  weight: FontWeight.w600,
                  color: AppColors.mute,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Grosse question d'un formulaire (« Où est la panne ? »).
class BigQuestion extends StatelessWidget {
  const BigQuestion(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 14, bottom: 4),
      child: Text(
        text,
        style: AppText.display(
          22,
          weight: FontWeight.w800,
          letterSpacing: -0.4,
          height: 1.25,
        ),
      ),
    );
  }
}

class SubText extends StatelessWidget {
  const SubText(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Text(text, style: AppText.body(14, color: AppColors.ink2)),
  );
}

/// Carte blanche à bord fin.
class FxPanel extends StatelessWidget {
  const FxPanel({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.radius = 22,
    this.color = Colors.white,
    this.borderColor = AppColors.line,
  });

  final Widget child;
  final EdgeInsets padding;
  final double radius;
  final Color color;
  final Color borderColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: padding,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: borderColor),
      ),
      child: child,
    );
  }
}

/// Chiffre qui s'incrémente jusqu'à sa valeur.
class CountUp extends StatelessWidget {
  const CountUp({super.key, required this.value, required this.style});

  final int value;
  final TextStyle style;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: value.toDouble()),
      duration: const Duration(milliseconds: 700),
      curve: Curves.easeOutCubic,
      builder: (context, v, _) => Text('${v.round()}', style: style),
    );
  }
}

/// Carte de chiffre clé (Signalements, Clôturés, Charge...).
class Kpi extends StatelessWidget {
  const Kpi({
    super.key,
    required this.title,
    required this.icon,
    required this.caption,
    this.count,
    this.text,
  });

  final String title;
  final String icon;
  final String caption;

  /// Un nombre qui s'anime. Sinon on affiche [text].
  final int? count;
  final String? text;

  @override
  Widget build(BuildContext context) {
    final style = AppText.display(
      28,
      weight: FontWeight.w800,
      letterSpacing: -0.8,
    );
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  title,
                  style: AppText.body(
                    12.5,
                    weight: FontWeight.w600,
                    color: AppColors.ink2,
                  ),
                ),
              ),
              Container(
                width: 30,
                height: 30,
                decoration: BoxDecoration(
                  color: AppColors.brand,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Center(
                  child: AppIcon(icon, size: 15, color: AppColors.ink),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          count != null
              ? CountUp(value: count!, style: style)
              : Text(text ?? '', style: style),
          Text(caption, style: AppText.body(12, color: AppColors.ink2)),
        ],
      ),
    );
  }
}

/// Deux cartes de chiffres côte à côte.
class KpiRow extends StatelessWidget {
  const KpiRow({super.key, required this.left, required this.right});

  final Widget left;
  final Widget right;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: LayoutBuilder(
        builder: (context, c) {
          if (c.maxWidth < Breakpoints.tablet) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [left, const SizedBox(height: 12), right],
            );
          }
          return IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(child: left),
                const SizedBox(width: 12),
                Expanded(child: right),
              ],
            ),
          );
        },
      ),
    );
  }
}

/// Bandeau noir (charge du technicien, chiffres du responsable).
class HeroCard extends StatelessWidget {
  const HeroCard({
    super.key,
    required this.title,
    required this.subtitle,
    required this.child,
  });

  final String title;
  final String subtitle;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(24),
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF0B0B0C), Color(0xFF2A2A26)],
          ),
        ),
        child: Stack(
          children: [
            Positioned(
              right: -50,
              top: -60,
              child: Container(
                width: 150,
                height: 150,
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [Color(0x99FFC400), Color(0x00FFC400)],
                    stops: [0, 0.65],
                  ),
                ),
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 260),
                  child: Text(
                    title,
                    style: AppText.display(
                      17,
                      color: Colors.white,
                      height: 1.3,
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  subtitle,
                  style: AppText.body(
                    13,
                    color: Colors.white.withValues(alpha: 0.8),
                  ),
                ),
                const SizedBox(height: 14),
                child,
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Un chiffre jaune avec son libellé, dans un bandeau noir.
class HeroStat extends StatelessWidget {
  const HeroStat({super.key, required this.value, required this.label});

  final int value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        CountUp(
          value: value,
          style: AppText.display(
            24,
            weight: FontWeight.w800,
            color: AppColors.brand,
          ),
        ),
        Text(
          label,
          style: AppText.body(
            11.5,
            color: Colors.white.withValues(alpha: 0.75),
          ),
        ),
      ],
    );
  }
}

/// Statistiques du bandeau noir : 4 colonnes sur grand écran, 2 sur téléphone.
class ResponsiveStats extends StatelessWidget {
  const ResponsiveStats({super.key, required this.children, this.spacing = 12});

  final List<Widget> children;
  final double spacing;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, c) {
        if (c.maxWidth >= Breakpoints.tablet) {
          return Row(
            children: [for (final child in children) Expanded(child: child)],
          );
        }
        final width = (c.maxWidth - spacing) / 2;
        return Wrap(
          spacing: spacing,
          runSpacing: 14,
          children: [
            for (final child in children) SizedBox(width: width, child: child),
          ],
        );
      },
    );
  }
}

/// Groupe de lignes dans une carte blanche (profil, salles, catégories).
class MenuGroup extends StatelessWidget {
  const MenuGroup({super.key, required this.children, this.radius = 20});

  final List<Widget> children;
  final double radius;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: AppColors.line),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          for (var i = 0; i < children.length; i++) ...[
            if (i > 0) const Divider(height: 1, color: AppColors.line),
            children[i],
          ],
        ],
      ),
    );
  }
}

/// Petit carré gris avec une icône.
class IconTile extends StatelessWidget {
  const IconTile(this.icon, {super.key});

  final String icon;

  @override
  Widget build(BuildContext context) => Container(
    width: 34,
    height: 34,
    decoration: BoxDecoration(
      color: AppColors.bg,
      borderRadius: BorderRadius.circular(11),
    ),
    child: Center(child: AppIcon(icon, size: 18, color: AppColors.ink2)),
  );
}

class MenuRow extends StatelessWidget {
  const MenuRow({
    super.key,
    required this.icon,
    required this.label,
    this.onTap,
    this.trailing,
    this.compact = false,
  });

  final String icon;
  final String label;
  final VoidCallback? onTap;
  final Widget? trailing;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: compact ? 14 : 16,
          vertical: compact ? 14 : 14,
        ),
        child: Row(
          children: [
            if (compact)
              AppIcon(icon, size: 18, color: AppColors.ink)
            else
              IconTile(icon),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                label,
                style: AppText.body(
                  compact ? 12.5 : 14.5,
                  weight: compact ? FontWeight.w500 : FontWeight.w600,
                ),
              ),
            ),
            trailing ?? const AppIcon('cr', size: 16, color: AppColors.mute),
          ],
        ),
      ),
    );
  }
}

/// Interrupteur noir et jaune.
class FxSwitch extends StatelessWidget {
  const FxSwitch({super.key, required this.on});

  final bool on;

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      width: 44,
      height: 26,
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: on ? AppColors.brand : AppColors.trackGrey,
        borderRadius: BorderRadius.circular(13),
      ),
      alignment: on ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        width: 20,
        height: 20,
        decoration: const BoxDecoration(
          color: Colors.white,
          shape: BoxShape.circle,
        ),
      ),
    );
  }
}

/// Carte de pastille d'état de charge : « Disponible » ou « Occupé (3/3) ».
class CapacityLabel extends StatelessWidget {
  const CapacityLabel({
    super.key,
    required this.activeCount,
    required this.max,
    this.onDark = false,
  });

  final int activeCount;
  final int max;
  final bool onDark;

  @override
  Widget build(BuildContext context) {
    final free = activeCount < max;
    final color = free
        ? AppColors.ok
        : (onDark ? const Color(0xFFFF6B6B) : AppColors.bad);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 6),
        Text(
          free ? 'Disponible' : 'Occupé ($activeCount/$max)',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: AppText.body(12, weight: FontWeight.w700, color: color),
        ),
      ],
    );
  }
}

/// Centre le contenu d'une page et ajoute les marges latérales.
class PageColumn extends StatelessWidget {
  const PageColumn({
    super.key,
    required this.children,
    this.max = Breakpoints.pageMax,
    this.bottom = 24,
    this.controller,
  });

  final List<Widget> children;
  final double max;
  final double bottom;
  final ScrollController? controller;

  @override
  Widget build(BuildContext context) {
    return ResponsiveBody(
      maxWidth: max,
      child: ListView(
        controller: controller,
        padding: EdgeInsets.fromLTRB(20, 0, 20, bottom),
        children: children,
      ),
    );
  }
}

/// Sliver avec les mêmes marges que [PageColumn] (pour mêler liste et grille).
class GutterSliver extends StatelessWidget {
  const GutterSliver({
    super.key,
    required this.sliver,
    this.max = Breakpoints.contentMax,
  });

  final Widget sliver;
  final double max;

  @override
  Widget build(BuildContext context) {
    final g = pageGutter(context, max: max);
    return SliverPadding(
      padding: EdgeInsets.symmetric(horizontal: g),
      sliver: sliver,
    );
  }
}

/// Barre d'action collée en bas d'un détail (Affecter, Commencer, Clôturer...).
class ActionBar extends StatelessWidget {
  const ActionBar({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final g = pageGutter(context, max: Breakpoints.pageMax);
    return Container(
      padding: EdgeInsets.fromLTRB(g, 12, g, 16),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0x00FFFFFF), AppColors.bg],
          stops: [0, 0.35],
        ),
      ),
      child: SafeArea(
        top: false,
        child: Row(
          children: [
            for (var i = 0; i < children.length; i++) ...[
              if (i > 0) const SizedBox(width: 10),
              Expanded(child: children[i]),
            ],
          ],
        ),
      ),
    );
  }
}

/// Une colonne de widgets dans un CustomScrollView, avec les mêmes marges que le reste.
class SliverColumn extends StatelessWidget {
  const SliverColumn({
    super.key,
    required this.children,
    this.max = Breakpoints.contentMax,
  });

  final List<Widget> children;
  final double max;

  @override
  Widget build(BuildContext context) {
    return GutterSliver(
      max: max,
      sliver: SliverList(delegate: SliverChildListDelegate(children)),
    );
  }
}

/// Liste dense répartie sur une ou deux colonnes de hauteur libre.
///
/// Contrairement à une grille, aucune hauteur n'est imposée : chaque carte
/// garde sa taille et rien n'est tronqué. Les éléments se lisent ligne par
/// ligne (1 à gauche, 2 à droite, 3 à gauche...).
class SplitList extends StatelessWidget {
  const SplitList({
    super.key,
    required this.itemCount,
    required this.itemBuilder,
    this.columns = 2,
    this.spacing = 12,
  });

  final int itemCount;
  final Widget Function(int index) itemBuilder;
  final int columns;
  final double spacing;

  @override
  Widget build(BuildContext context) {
    if (columns < 2) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [for (var i = 0; i < itemCount; i++) itemBuilder(i)],
      );
    }
    final lanes = List.generate(columns, (_) => <Widget>[]);
    for (var i = 0; i < itemCount; i++) {
      lanes[i % columns].add(itemBuilder(i));
    }
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (var lane = 0; lane < lanes.length; lane++) ...[
          if (lane > 0) SizedBox(width: spacing),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: lanes[lane],
            ),
          ),
        ],
      ],
    );
  }
}
