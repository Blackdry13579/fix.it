import 'package:flutter/material.dart';

import '../icons/app_icon.dart';
import '../theme/app_colors.dart';
import '../theme/app_text.dart';

/// Pastille de filtre : blanche, ou noire quand elle est choisie.
class FxChip extends StatelessWidget {
  const FxChip({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    this.icon,
    this.count,
    this.compact = false,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final String? icon;
  final int? count;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final fg = selected ? Colors.white : AppColors.ink2;
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      child: Material(
        color: selected ? AppColors.ink : Colors.white,
        shape: StadiumBorder(
          side: BorderSide(color: selected ? AppColors.ink : AppColors.line),
        ),
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: onTap,
          child: Padding(
            padding: EdgeInsets.symmetric(
              horizontal: compact ? 11 : 14,
              vertical: compact ? 6 : 9,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (icon != null) ...[
                  AppIcon(icon!, size: 15, color: fg),
                  const SizedBox(width: 6),
                ],
                Text(
                  label,
                  style: AppText.body(
                    compact ? 12 : 13.5,
                    weight: FontWeight.w600,
                    color: fg,
                  ),
                ),
                if (count != null) ...[
                  const SizedBox(width: 6),
                  Text(
                    '$count',
                    style: AppText.body(
                      13.5,
                      weight: FontWeight.w800,
                      color: fg,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Une ligne de pastilles qu'on fait défiler sur le côté.
class FxChipRow extends StatelessWidget {
  const FxChipRow({super.key, required this.chips});

  final List<Widget> chips;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          for (var i = 0; i < chips.length; i++) ...[
            if (i > 0) const SizedBox(width: 8),
            chips[i],
          ],
        ],
      ),
    );
  }
}

/// Des pastilles qui passent à la ligne.
class FxChipWrap extends StatelessWidget {
  const FxChipWrap({super.key, required this.chips});

  final List<Widget> chips;

  @override
  Widget build(BuildContext context) =>
      Wrap(spacing: 8, runSpacing: 8, children: chips);
}

/// Deux ou trois onglets dans une barre grise (ex. « Mes signalements » / « Campus »).
class FxSegmented extends StatelessWidget {
  const FxSegmented({
    super.key,
    required this.labels,
    required this.index,
    required this.onChanged,
  });

  final List<String> labels;
  final int index;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: const Color(0xFFEBEBE5),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          for (var i = 0; i < labels.length; i++)
            Expanded(
              child: Semantics(
                button: true,
                selected: i == index,
                label: labels[i],
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => onChanged(i),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    decoration: BoxDecoration(
                      color: i == index ? Colors.white : Colors.transparent,
                      borderRadius: BorderRadius.circular(11),
                      boxShadow: i == index
                          ? const [
                              BoxShadow(
                                color: Color(0x1A0E1A2B),
                                blurRadius: 8,
                                offset: Offset(0, 2),
                              ),
                            ]
                          : null,
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      labels[i],
                      overflow: TextOverflow.ellipsis,
                      style: AppText.body(
                        14,
                        weight: FontWeight.w600,
                        color: i == index ? AppColors.ink : AppColors.ink2,
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
