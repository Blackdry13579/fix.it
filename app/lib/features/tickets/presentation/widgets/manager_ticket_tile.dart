import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text.dart';
import '../../../../core/utils/format.dart';
import '../../domain/entities/ticket.dart';

/// Carte compacte des listes manager/admin, avec la photo réelle si disponible.
class ManagerTicketTile extends StatelessWidget {
  const ManagerTicketTile({
    super.key,
    required this.ticket,
    this.intervention = false,
  });
  final Ticket ticket;
  final bool intervention;

  @override
  Widget build(BuildContext context) {
    if (intervention) return _ManagerMissionTile(ticket);
    final image = ticket.photos.isNotEmpty
        ? ticket.photos.first
        : ticket.photoUrl;
    final fallback = Container(
      color: const Color(0xfff4f4f5),
      child: Icon(
        _icon(ticket.categoryIcon, ticket.categoryArt),
        color: const Color(0xff52525b),
        size: 26,
      ),
    );
    final blocked = ticket.isBlocked && !ticket.isClosed;
    final status = blocked ? 'Bloquée' : ticket.status.label;
    final color = blocked
        ? const Color(0xffb91c1c)
        : ticket.isClosed
        ? const Color(0xff217a42)
        : ticket.status == TicketStatus.inProgress
        ? const Color(0xff2563eb)
        : const Color(0xffc46b09);
    final bg = blocked
        ? const Color(0xfffee2e2)
        : ticket.isClosed
        ? const Color(0xffe8f6ed)
        : const Color(0xffFFF3CD);
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: () => context.push('/ticket/${ticket.id}'),
          child: Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              border: Border.all(
                color: blocked
                    ? const Color(0xfffecaca)
                    : const Color(0xffe8e8e8),
              ),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (!intervention) ...[
                      ClipRRect(
                        borderRadius: BorderRadius.circular(10),
                        child: SizedBox(
                          width: 58,
                          height: 58,
                          child: image.isEmpty
                              ? fallback
                              : Image.network(
                                  image,
                                  fit: BoxFit.cover,
                                  errorBuilder: (_, __, ___) => fallback,
                                  loadingBuilder: (_, child, progress) =>
                                      progress == null ? child : fallback,
                                ),
                        ),
                      ),
                      const SizedBox(width: 10),
                    ],
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  ticket.code,
                                  style: AppText.body(
                                    10.5,
                                    color: AppColors.mute,
                                  ),
                                ),
                              ),
                              Text(
                                whenShort(ticket.createdAt),
                                style: AppText.body(
                                  10.5,
                                  color: AppColors.mute,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(
                            ticket.title,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: AppText.body(13.5, weight: FontWeight.w700),
                          ),
                          const SizedBox(height: 4),
                          Row(
                            children: [
                              const Icon(
                                LucideIcons.mapPin,
                                size: 13,
                                color: AppColors.mute,
                              ),
                              const SizedBox(width: 3),
                              Expanded(
                                child: Text(
                                  '${ticket.placeName}${ticket.room.isEmpty ? '' : ' · ${ticket.room}'}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: AppText.body(
                                    11,
                                    color: AppColors.mute,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          if (!intervention &&
                              ticket.reporterName != null &&
                              ticket.reporterName!.isNotEmpty) ...[
                            const SizedBox(height: 4),
                            Text(
                              'Par ${ticket.reporterName}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppText.body(10.5, color: AppColors.mute),
                            ),
                          ],
                          if (intervention && ticket.technician != null) ...[
                            const SizedBox(height: 6),
                            Text(
                              ticket.technician!.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppText.body(11, color: AppColors.ink2),
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    if (intervention || ticket.status != TicketStatus.fresh)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: bg,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          status,
                          style: AppText.body(
                            10,
                            color: color,
                            weight: FontWeight.w600,
                          ),
                        ),
                      )
                    else
                      const Icon(
                        LucideIcons.chevronRight,
                        size: 18,
                        color: AppColors.mute,
                      ),
                  ],
                ),
                if (blocked && ticket.block?.reasonLabel != null) ...[
                  const SizedBox(height: 10),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: const Color(0xfffef2f2),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      ticket.block!.reasonLabel,
                      style: AppText.body(11, color: const Color(0xffb91c1c)),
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

class _ManagerMissionTile extends StatelessWidget {
  const _ManagerMissionTile(this.ticket);
  final Ticket ticket;
  @override
  Widget build(BuildContext context) {
    final blocked = ticket.isBlocked && !ticket.isClosed;
    final status = blocked
        ? 'Bloquée'
        : ticket.status == TicketStatus.assigned
        ? 'Affectée'
        : ticket.isClosed
        ? 'Clôturée'
        : 'En cours';
    final statusColor = blocked
        ? const Color(0xffdc2626)
        : ticket.isClosed
        ? const Color(0xff16803c)
        : ticket.status == TicketStatus.assigned
        ? const Color(0xffc46b09)
        : const Color(0xff2563eb);
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          onTap: () => context.push('/ticket/${ticket.id}'),
          borderRadius: BorderRadius.circular(12),
          child: Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              border: Border.all(
                color: blocked
                    ? const Color(0xfffecaca)
                    : const Color(0xffe8e8e8),
              ),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            ticket.code,
                            style: AppText.body(10.5, color: AppColors.mute),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            ticket.title,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: AppText.body(13, weight: FontWeight.w700),
                          ),
                          const SizedBox(height: 4),
                          Row(
                            children: [
                              const Icon(
                                LucideIcons.mapPin,
                                size: 12,
                                color: AppColors.mute,
                              ),
                              const SizedBox(width: 3),
                              Expanded(
                                child: Text(
                                  '${ticket.placeName}${ticket.room.isEmpty ? '' : ' · ${ticket.room}'}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: AppText.body(
                                    10.5,
                                    color: AppColors.mute,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 10),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          status,
                          style: AppText.body(
                            10.5,
                            color: statusColor,
                            weight: FontWeight.w700,
                          ),
                        ),
                        if (ticket.technician != null) ...[
                          const SizedBox(height: 5),
                          ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 120),
                            child: Text(
                              ticket.technician!.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppText.body(10.5, color: AppColors.mute),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
                if (blocked && ticket.block != null) ...[
                  const SizedBox(height: 10),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: const Color(0xfffef2f2),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      ticket.block!.reasonLabel,
                      style: AppText.body(11, color: const Color(0xffb91c1c)),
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

IconData _icon(String key, String art) {
  final value = '$key $art'.toLowerCase();
  if (value.contains('electric') ||
      value.contains('zap') ||
      value.contains('bolt')) {
    return LucideIcons.zap;
  }
  if (value.contains('drop') ||
      value.contains('water') ||
      value.contains('plomb')) {
    return LucideIcons.droplets;
  }
  if (value.contains('wifi') || value.contains('internet')) {
    return LucideIcons.wifi;
  }
  if (value.contains('computer') || value.contains('monitor')) {
    return LucideIcons.monitor;
  }
  if (value.contains('snow') || value.contains('clim')) {
    return LucideIcons.wind;
  }
  if (value.contains('door') || value.contains('lock')) {
    return LucideIcons.lockKeyhole;
  }
  return LucideIcons.wrench;
}
