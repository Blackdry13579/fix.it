import 'package:flutter/material.dart';

import '../../../../core/icons/app_icon.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text.dart';
import '../../domain/entities/ticket.dart';

/// Petite pastille ronde avec un point de couleur (Nouveau, Affecté, En cours, Clôturé).
class FxPill extends StatelessWidget {
  const FxPill({
    super.key,
    required this.label,
    required this.color,
    this.textColor,
  });

  final String label;
  final Color color;
  final Color? textColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
      decoration: BoxDecoration(
        color: Color.alphaBlend(color.withValues(alpha: 0.16), Colors.white),
        borderRadius: BorderRadius.circular(99),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 5),
          Text(
            label,
            style: AppText.body(
              11.5,
              weight: FontWeight.w700,
              color: textColor ?? color,
            ),
          ),
        ],
      ),
    );
  }
}

Color statusColor(TicketStatus s) => switch (s) {
  TicketStatus.fresh => AppColors.ink,
  TicketStatus.assigned => AppColors.grey,
  TicketStatus.inProgress => AppColors.brand,
  TicketStatus.closed => AppColors.ok,
};

class StatusPill extends StatelessWidget {
  const StatusPill(this.status, {super.key});

  final TicketStatus status;

  @override
  Widget build(BuildContext context) => FxPill(
    label: status.label,
    color: statusColor(status),
    textColor: status == TicketStatus.inProgress
        ? const Color(0xFF6B4F00)
        : null,
  );
}

Color priorityColor(Priority p) => switch (p) {
  Priority.urgent => AppColors.bad,
  Priority.medium => const Color(0xFF8A6700),
  Priority.low => AppColors.grey,
};

class PriorityTag extends StatelessWidget {
  const PriorityTag(this.priority, {super.key});

  final Priority priority;

  @override
  Widget build(BuildContext context) {
    final c = priorityColor(priority);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        AppIcon('flag', size: 13, color: c),
        const SizedBox(width: 4),
        Text(
          priority.label,
          style: AppText.body(11.5, weight: FontWeight.w700, color: c),
        ),
      ],
    );
  }
}

class BlockedTag extends StatelessWidget {
  const BlockedTag({super.key});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        const AppIcon('alert', size: 13, color: AppColors.bad),
        const SizedBox(width: 4),
        Text(
          'Bloqué',
          style: AppText.body(
            11.5,
            weight: FontWeight.w700,
            color: AppColors.bad,
          ),
        ),
      ],
    );
  }
}
