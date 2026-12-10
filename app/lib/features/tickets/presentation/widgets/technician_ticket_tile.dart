import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../profile/presentation/cubit/settings_cubit.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text.dart';
import '../../../../core/utils/format.dart';
import '../../domain/entities/ticket.dart';

/// Carte compacte d'une intervention, avec la photo réelle quand elle existe.
class TechnicianTicketTile extends StatelessWidget {
  const TechnicianTicketTile({super.key, required this.ticket});
  final Ticket ticket;

  @override
  Widget build(BuildContext context) {
    final tr = context.watch<SettingsCubit>().state.t;
    final image = ticket.photos.isNotEmpty
        ? ticket.photos.first
        : ticket.photoUrl;
    final blocked = ticket.isBlocked && !ticket.isClosed;
    final status = tr(blocked ? 'Bloquée' : ticket.status.label);
    final statusColor = blocked
        ? const Color(0xFFB73B35)
        : ticket.isClosed
        ? const Color(0xFF258452)
        : ticket.status == TicketStatus.inProgress
        ? const Color(0xFF2865B0)
        : const Color(0xFFAD7200);
    final fallback = Container(
      color: const Color(0xFFF4F4F4),
      child: Icon(
        _categoryIcon(ticket),
        color: const Color(0xFF777777),
        size: 24,
      ),
    );
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: () => context.push('/ticket/${ticket.id}'),
          child: Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              border: Border.all(
                color: blocked ? const Color(0xFFF0CACA) : AppColors.line,
              ),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(9),
                  child: SizedBox(
                    width: 54,
                    height: 54,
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
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              ticket.code,
                              style: AppText.body(10, color: AppColors.mute),
                            ),
                          ),
                          Text(
                            whenShort(ticket.createdAt),
                            style: AppText.body(10, color: AppColors.mute),
                          ),
                        ],
                      ),
                      const SizedBox(height: 3),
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
                            size: 13,
                            color: AppColors.mute,
                          ),
                          const SizedBox(width: 3),
                          Expanded(
                            child: Text(
                              '${ticket.placeName}${ticket.room.isEmpty ? '' : ' · ${ticket.room}'}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppText.body(11, color: AppColors.ink2),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 8,
                        runSpacing: 4,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Text(
                            status,
                            style: AppText.body(
                              10.5,
                              weight: FontWeight.w600,
                              color: statusColor,
                            ),
                          ),
                          Text(
                            '· ${tr(ticket.priority.label)}',
                            style: AppText.body(
                              10.5,
                              color: ticket.priority == Priority.urgent
                                  ? const Color(0xFFB73B35)
                                  : AppColors.ink2,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 5),
                const Icon(
                  LucideIcons.chevronRight,
                  size: 17,
                  color: AppColors.mute,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

IconData _categoryIcon(Ticket ticket) {
  final value = '${ticket.categoryIcon} ${ticket.categoryArt}'.toLowerCase();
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
  if (value.contains('snow') || value.contains('clim')) return LucideIcons.wind;
  if (value.contains('door') || value.contains('lock')) {
    return LucideIcons.lockKeyhole;
  }
  return LucideIcons.wrench;
}
