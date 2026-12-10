import 'package:flutter/material.dart';

import '../../../../core/widgets/fx_chip.dart';
import '../../domain/entities/ticket.dart';

/// Pastilles « Tous · Nouveau · Affecté · En cours · Clôturé ».
class StatusFilter extends StatelessWidget {
  const StatusFilter({
    super.key,
    required this.selected,
    required this.onChanged,
    this.withNew = true,
    this.counts,
  });

  final TicketStatus? selected;
  final ValueChanged<TicketStatus?> onChanged;

  /// false pour le technicien : il ne voit jamais « Nouveau ».
  final bool withNew;

  /// Si fourni, affiche le nombre à côté de chaque état (null = Tous).
  final Map<TicketStatus?, int>? counts;

  @override
  Widget build(BuildContext context) {
    final options = <TicketStatus?>[
      null,
      if (withNew) TicketStatus.fresh,
      TicketStatus.assigned,
      TicketStatus.inProgress,
      TicketStatus.closed,
    ];
    return FxChipRow(
      chips: [
        for (final o in options)
          FxChip(
            label: o?.label ?? 'Tous',
            selected: selected == o,
            count: counts?[o],
            onTap: () => onChanged(o),
          ),
      ],
    );
  }
}
