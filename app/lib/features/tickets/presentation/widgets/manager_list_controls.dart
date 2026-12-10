import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/icons/management_icons.dart';
import '../../../../core/theme/app_text.dart';
import '../../domain/entities/ticket.dart';

class ManagerTabs extends StatelessWidget {
  const ManagerTabs({
    super.key,
    required this.labels,
    required this.index,
    required this.onChanged,
    this.radius = 24,
  });
  final List<String> labels;
  final int index;
  final ValueChanged<int> onChanged;
  final double radius;
  @override
  Widget build(BuildContext context) => Row(
    children: [
      for (final (i, label) in labels.indexed) ...[
        if (i > 0) const SizedBox(width: 7),
        Expanded(
          child: InkWell(
            onTap: () => onChanged(i),
            borderRadius: BorderRadius.circular(radius),
            child: Column(
              children: [
                AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  height: 40,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: i == index
                        ? const Color(0xffFFF3CD)
                        : const Color(0xfff3f3f3),
                    borderRadius: BorderRadius.circular(radius),
                  ),
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.body(
                      11.5,
                      weight: FontWeight.w600,
                      color: i == index ? AppColors.ink : AppColors.ink2,
                    ),
                  ),
                ),
                const SizedBox(height: 5),
                AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  height: 3,
                  decoration: BoxDecoration(
                    color: i == index ? AppColors.brand : Colors.transparent,
                    borderRadius: BorderRadius.circular(3),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    ],
  );
}

class ManagerSearch extends StatelessWidget {
  const ManagerSearch({
    super.key,
    required this.onChanged,
    required this.onFilter,
    this.filterActive = false,
    this.hint = 'Rechercher...',
    this.filterTooltip = 'Filtres',
  });
  final ValueChanged<String> onChanged;
  final VoidCallback onFilter;
  final bool filterActive;
  final String hint;
  final String filterTooltip;
  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(
        child: SizedBox(
          height: 43,
          child: TextField(
            onChanged: onChanged,
            style: AppText.body(13),
            decoration: InputDecoration(
              hintText: hint,
              hintStyle: AppText.body(12, color: AppColors.mute),
              prefixIcon: const Icon(
                LucideIcons.search,
                size: 20,
                color: AppColors.mute,
              ),
              filled: true,
              fillColor: const Color(0xfff7f7f7),
              contentPadding: EdgeInsets.zero,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(24),
                borderSide: const BorderSide(color: Color(0xffe8e8e8)),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(24),
                borderSide: const BorderSide(color: Color(0xffe8e8e8)),
              ),
            ),
          ),
        ),
      ),
      const SizedBox(width: 5),
      IconButton(
        tooltip: filterTooltip,
        onPressed: onFilter,
        icon: Badge(
          isLabelVisible: filterActive,
          child: const FixitFilterIcon(size: 25),
        ),
      ),
    ],
  );
}

class ManagerFilters {
  const ManagerFilters([this.groups = const {}]);
  final Map<String, Set<String>> groups;
  bool get isActive => groups.values.any((items) => items.isNotEmpty);
  bool matches(Ticket ticket) {
    for (final entry in groups.entries) {
      if (entry.value.isEmpty) continue;
      final actual = switch (entry.key) {
        'Catégorie' => ticket.categoryName,
        'Bâtiment' => ticket.placeName,
        'Statut' => ticket.status.label,
        'Priorité' => ticket.priority.label,
        'Technicien' => ticket.technician?.name ?? '',
        'Date' => '',
        _ => '',
      };
      if (entry.key == 'Date') {
        if (!entry.value.any(
          (value) => _matchesDate(ticket.createdAt, value),
        )) {
          return false;
        }
      } else if (!entry.value.contains(actual)) {
        return false;
      }
    }
    return true;
  }
}

bool _matchesDate(DateTime date, String period) {
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final local = date.toLocal();
  final day = DateTime(local.year, local.month, local.day);
  if (period == 'Aujourd’hui') return day == today;
  if (period == 'Cette semaine') {
    return !day.isBefore(today.subtract(Duration(days: today.weekday - 1))) &&
        !day.isAfter(today);
  }
  if (period == 'Ce mois-ci') {
    return day.year == today.year &&
        day.month == today.month &&
        !day.isAfter(today);
  }
  final chosen = DateTime.tryParse(period);
  return chosen != null &&
      day == DateTime(chosen.year, chosen.month, chosen.day);
}

Future<ManagerFilters?> managerChooseFilter(
  BuildContext context, {
  required String title,
  required List<String> values,
  ManagerFilters selected = const ManagerFilters(),
}) {
  final pending = <String, Set<String>>{
    for (final e in selected.groups.entries) e.key: {...e.value},
  };
  final groups = <String, List<String>>{};
  for (final value in values) {
    final split = value.indexOf(' : ');
    if (split < 0) continue;
    final name = value.substring(0, split), option = value.substring(split + 3);
    (groups[name] ??= []).add(option);
  }
  groups['Date'] = [
    'Aujourd’hui',
    'Cette semaine',
    'Ce mois-ci',
    'Date personnalisée',
  ];
  return showGeneralDialog<ManagerFilters>(
    context: context,
    useRootNavigator: true,
    barrierDismissible: true,
    barrierLabel: 'Fermer les filtres',
    barrierColor: Colors.transparent,
    transitionDuration: const Duration(milliseconds: 180),
    transitionBuilder: (context, animation, secondary, child) =>
        FadeTransition(opacity: animation, child: child),
    pageBuilder: (context, animation, secondary) => SafeArea(
      child: Align(
        alignment: Alignment.topRight,
        child: Padding(
          padding: const EdgeInsets.only(top: 185, right: 16),
          child: Material(
            color: Colors.white,
            elevation: 8,
            borderRadius: BorderRadius.circular(12),
            child: SizedBox(
              width: 285,
              child: StatefulBuilder(
                builder: (context, setState) => Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              title,
                              style: AppText.body(13, weight: FontWeight.w700),
                            ),
                          ),
                          IconButton(
                            visualDensity: VisualDensity.compact,
                            tooltip: 'Fermer',
                            onPressed: () => Navigator.pop(context),
                            icon: const Icon(LucideIcons.x, size: 18),
                          ),
                        ],
                      ),
                      Flexible(
                        child: SingleChildScrollView(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              for (final group in groups.entries)
                                ExpansionTile(
                                  expansionAnimationStyle: const AnimationStyle(
                                    duration: Duration(milliseconds: 400),
                                    reverseDuration: Duration(
                                      milliseconds: 400,
                                    ),
                                    curve: Curves.easeInOutCubic,
                                    reverseCurve: Curves.easeInOutCubic,
                                  ),
                                  dense: true,
                                  tilePadding: EdgeInsets.zero,
                                  childrenPadding: EdgeInsets.zero,
                                  title: Text(
                                    group.key,
                                    style: AppText.body(
                                      12,
                                      weight: FontWeight.w600,
                                    ),
                                  ),
                                  children: [
                                    for (final option in group.value)
                                      CheckboxListTile(
                                        dense: true,
                                        controlAffinity:
                                            ListTileControlAffinity.leading,
                                        contentPadding: EdgeInsets.zero,
                                        visualDensity: VisualDensity.compact,
                                        value:
                                            group.key == 'Date' &&
                                                option == 'Date personnalisée'
                                            ? (pending['Date']?.any(
                                                    (x) =>
                                                        DateTime.tryParse(x) !=
                                                        null,
                                                  ) ??
                                                  false)
                                            : (pending[group.key]?.contains(
                                                    option,
                                                  ) ??
                                                  false),
                                        onChanged: (checked) async {
                                          var value = option;
                                          if (group.key == 'Date' &&
                                              option == 'Date personnalisée' &&
                                              checked == true) {
                                            final date = await showDatePicker(
                                              context: context,
                                              initialDate: DateTime.now(),
                                              firstDate: DateTime(2000),
                                              lastDate: DateTime.now(),
                                            );
                                            if (date == null ||
                                                !context.mounted) {
                                              return;
                                            }
                                            value =
                                                '${date.year.toString().padLeft(4, '0')}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
                                          }
                                          setState(() {
                                            final current = pending.putIfAbsent(
                                              group.key,
                                              () => <String>{},
                                            );
                                            if (group.key == 'Date') {
                                              current.clear();
                                            }
                                            if (checked == true) {
                                              current.add(value);
                                            } else {
                                              current.remove(value);
                                            }
                                          });
                                        },
                                        title: Text(
                                          option,
                                          style: AppText.body(11.5),
                                        ),
                                      ),
                                  ],
                                ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton(
                              onPressed: () => setState(pending.clear),
                              child: const FittedBox(
                                child: Text('Réinitialiser'),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: FilledButton(
                              style: FilledButton.styleFrom(
                                backgroundColor: AppColors.brand,
                                foregroundColor: AppColors.ink,
                              ),
                              onPressed: () => Navigator.pop(
                                context,
                                ManagerFilters(pending),
                              ),
                              child: const FittedBox(child: Text('Appliquer')),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}
