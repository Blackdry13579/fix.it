import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/icons/app_icon.dart';
import '../../../../core/responsive/responsive.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text.dart';
import '../../../../core/utils/format.dart';
import '../../../../core/widgets/category_art.dart';
import '../../../../core/widgets/fx_layout.dart';
import '../../../../core/widgets/fx_states.dart';
import '../../../notifications/presentation/bloc/notifications_bloc.dart'
    show LoadStatus;
import '../../domain/entities/ticket.dart';
import 'status_pill.dart';

/// Carte d'une panne dans une liste : image, numéro, état, titre, lieu, urgence.
class TicketCard extends StatelessWidget {
  const TicketCard({
    super.key,
    required this.ticket,
    required this.trailing,
    this.compact = false,
  });

  final Ticket ticket;

  /// Petit texte en bas à droite (heure ou nom du technicien).
  final String trailing;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final t = ticket;
    return Semantics(
      button: true,
      label: '${t.code} ${t.title}, ${t.status.label}',
      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(compact ? 16 : 20),
        child: InkWell(
          borderRadius: BorderRadius.circular(compact ? 16 : 20),
          onTap: () => context.push('/ticket/${t.id}'),
          child: Container(
            padding: EdgeInsets.all(compact ? 8 : 10),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(compact ? 16 : 20),
              border: Border.all(color: AppColors.line),
            ),
            child: Row(
              children: [
                CategoryArt(
                  t.categoryArt,
                  width: compact ? 76 : 88,
                  height: compact ? 84 : 96,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              t.code,
                              style: AppText.body(
                                11.5,
                                weight: FontWeight.w700,
                                color: AppColors.mute,
                                letterSpacing: 0.2,
                              ),
                            ),
                          ),
                          StatusPill(t.status),
                        ],
                      ),
                      Text(
                        t.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppText.body(
                          15,
                          weight: FontWeight.w700,
                          height: 1.25,
                        ),
                      ),
                      Row(
                        children: [
                          const AppIcon('pin', size: 13, color: AppColors.ink2),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Text(
                              '${t.placeName} · ${t.roomLabel}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppText.body(12.5, color: AppColors.ink2),
                            ),
                          ),
                        ],
                      ),
                      Row(
                        children: [
                          PriorityTag(t.priority),
                          if (t.isBlocked) ...[
                            const SizedBox(width: 10),
                            const BlockedTag(),
                          ],
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              trailing,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              textAlign: TextAlign.end,
                              style: AppText.body(12, color: AppColors.mute),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Texte en bas à droite d'une carte : nom du technicien (responsable) ou heure.
String ticketTrailing(Ticket t, {required bool forManager}) {
  if (forManager) {
    return t.technician == null ? 'Non affecté' : firstName(t.technician!.name);
  }
  return whenShort(t.createdAt);
}

/// Liste de cartes : chargement, erreur, vide, ou grille de 1 à 3 colonnes selon la largeur.
class TicketSliver extends StatelessWidget {
  const TicketSliver({
    super.key,
    required this.items,
    required this.status,
    required this.empty,
    required this.onRetry,
    this.forManager = false,
    this.compact = false,
  });

  final List<Ticket> items;
  final LoadStatus status;
  final Widget empty;
  final VoidCallback onRetry;
  final bool forManager;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final loading =
        status == LoadStatus.initial || status == LoadStatus.loading;
    if (status == LoadStatus.failure && items.isEmpty) {
      return SliverToBoxAdapter(child: ErrorState(onRetry: onRetry));
    }
    if (items.isEmpty && !loading) return SliverToBoxAdapter(child: empty);

    final count = loading ? 3 : items.length;
    return SliverLayoutBuilder(
      builder: (context, _) {
        return GutterSliver(
          sliver: SliverGrid(
            gridDelegate: gridDelegate(
              columns: context.gridColumns,
              mainAxisExtent: compact
                  ? MediaQuery.textScalerOf(context).scale(104).clamp(104, 260)
                  : 118,
            ),
            delegate: SliverChildBuilderDelegate(
              (_, i) => loading
                  ? const SkeletonCard()
                  : TicketCard(
                      ticket: items[i],
                      compact: compact,
                      trailing: ticketTrailing(
                        items[i],
                        forManager: forManager,
                      ),
                    ),
              childCount: count,
            ),
          ),
        );
      },
    );
  }
}

/// Pour les pages « formulaire » : les mêmes cartes, mais en simple colonne centrée.
class TicketColumn extends StatelessWidget {
  const TicketColumn({super.key, required this.items});

  final List<Ticket> items;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, c) {
        final cols = columnsForWidth(c.maxWidth);
        return GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: cols,
            mainAxisExtent: 118,
            mainAxisSpacing: 12,
            crossAxisSpacing: 12,
          ),
          itemCount: items.length,
          itemBuilder: (_, i) => TicketCard(
            ticket: items[i],
            trailing: ticketTrailing(items[i], forManager: false),
          ),
        );
      },
    );
  }
}
