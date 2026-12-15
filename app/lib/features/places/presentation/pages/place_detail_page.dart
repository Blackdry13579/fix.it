import '../../../../core/shell/management_frame.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/icons/app_icon.dart';
import '../../../../core/responsive/responsive.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text.dart';
import '../../../../core/utils/format.dart';
import '../../../../core/widgets/fx_button.dart';
import '../../../../core/widgets/fx_layout.dart';
import '../../../../core/widgets/fx_overlays.dart';
import '../../../../core/widgets/fx_states.dart';
import '../../../notifications/presentation/bloc/notifications_bloc.dart'
    show LoadStatus;
import '../../domain/entities/place.dart';
import '../bloc/places_bloc.dart';
import 'places_page.dart' show showPlaceSheet;
import 'room_sheet.dart';

/// Salles d'un lieu : ajouter, modifier, supprimer ; modifier ou supprimer le lieu.
class PlaceDetailPage extends StatefulWidget {
  const PlaceDetailPage({super.key, required this.id});

  final String id;

  @override
  State<PlaceDetailPage> createState() => _PlaceDetailPageState();
}

class _PlaceDetailPageState extends State<PlaceDetailPage> {
  bool _pending = false;

  Future<void> _deletePlace(BuildContext context, Place p) async {
    final ok = await confirmDialog(
      context,
      icon: 'trash',
      title: 'Supprimer ce lieu ?',
      text: '${p.name} et ses salles ne seront plus proposés aux demandeurs.',
      confirmLabel: 'Supprimer',
    );
    if (ok && context.mounted) {
      _pending = true;
      context.read<PlacesBloc>().add(PlaceDeleted(p.id));
    }
  }

  Future<void> _deleteRoom(BuildContext context, Place p, Room r) async {
    final ok = await confirmDialog(
      context,
      icon: 'trash',
      title: 'Supprimer cette salle ?',
      text: '« ${r.name} » ne sera plus proposée.',
      confirmLabel: 'Supprimer',
    );
    if (ok && context.mounted) {
      _pending = true;
      context.read<PlacesBloc>().add(RoomDeleted(placeId: p.id, roomId: r.id));
    }
  }

  @override
  Widget build(BuildContext context) {
    return MultiBlocListener(
      listeners: [
        BlocListener<PlacesBloc, PlacesState>(
          listenWhen: (a, b) => b.notice != null && a.notice != b.notice,
          listener: (context, s) {
            if (_pending) showToastRoot(s.notice!.text);
          },
        ),
        BlocListener<PlacesBloc, PlacesState>(
          listenWhen: (a, b) =>
              b.deletedPlaceId == widget.id &&
              a.deletedPlaceId != b.deletedPlaceId,
          listener: (context, s) {
            if (context.canPop()) context.pop();
          },
        ),
      ],
      child: Scaffold(
        body: SafeArea(
          child: BlocBuilder<PlacesBloc, PlacesState>(
            builder: (context, s) {
              final p = s.byId(widget.id);
              if (p == null) {
                if (s.status == LoadStatus.initial ||
                    s.status == LoadStatus.loading) {
                  return const PageColumn(
                    max: 720,
                    children: [
                      ManagementTopBar(title: 'Lieu'),
                      SkeletonCard(),
                    ],
                  );
                }
                if (s.status == LoadStatus.failure) {
                  return PageColumn(
                    max: 720,
                    children: [
                      const ManagementTopBar(title: 'Lieu'),
                      ErrorState(
                        text: 'Impossible de charger ce lieu.',
                        onRetry: () => context.read<PlacesBloc>().add(
                          const PlacesRequested(),
                        ),
                      ),
                    ],
                  );
                }
                return const PageColumn(
                  max: 720,
                  children: [
                    ManagementTopBar(title: 'Lieu'),
                    EmptyState(
                      title: 'Introuvable',
                      text: 'Ce lieu n’existe plus.',
                      icon: 'building',
                    ),
                  ],
                );
              }
              return PageColumn(
                max: context.isDesktop ? 900 : 720,
                children: [
                  ManagementTopBar(title: p.name),
                  if (!context.isDesktop)
                    Align(
                      alignment: Alignment.centerRight,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          FxIconButton(
                            icon: 'edit',
                            tooltip: 'Modifier le lieu',
                            onPressed: () => showPlaceSheet(context, place: p),
                          ),
                          const SizedBox(width: 6),
                          FxIconButton(
                            icon: 'plus',
                            dark: true,
                            tooltip: 'Ajouter une salle',
                            onPressed: () => showRoomSheet(context, p),
                          ),
                        ],
                      ),
                    ),
                  SubText(
                    '${p.kind} · ${'${p.rooms.length} ${plural(p.rooms.length, 'salle', 'salles')}'} ou endroits',
                  ),
                  const SizedBox(height: 4),
                  if (!context.isDesktop) ...[
                    _roomsPanel(context, p),
                    const SizedBox(height: 16),
                    FxButton(
                      label: 'Supprimer ce lieu',
                      icon: 'trash',
                      style: FxButtonStyle.ghost,
                      expand: true,
                      onPressed: () => _deletePlace(context, p),
                    ),
                  ] else
                    Row(
                      key: const ValueKey('place-detail-desktop'),
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(child: _roomsPanel(context, p)),
                        const SizedBox(width: 20),
                        SizedBox(
                          width: 280,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              FxButton(
                                label: 'Ajouter une salle',
                                icon: 'plus',
                                expand: true,
                                onPressed: () => showRoomSheet(context, p),
                              ),
                              const SizedBox(height: 10),
                              FxButton(
                                label: 'Modifier le lieu',
                                icon: 'edit',
                                style: FxButtonStyle.ghost,
                                expand: true,
                                onPressed: () =>
                                    showPlaceSheet(context, place: p),
                              ),
                              const SizedBox(height: 10),
                              FxButton(
                                label: 'Supprimer ce lieu',
                                icon: 'trash',
                                style: FxButtonStyle.ghost,
                                expand: true,
                                onPressed: () => _deletePlace(context, p),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  /// Liste des salles, partagée entre le mobile et la colonne de gauche.
  Widget _roomsPanel(BuildContext context, Place p) {
    if (p.rooms.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppColors.line),
        ),
        child: Text(
          'Aucune salle. Ajoutez la première.',
          style: AppText.body(14, color: AppColors.mute),
        ),
      );
    }
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.line),
      ),
      child: Column(
        children: [
          for (final (i, r) in p.rooms.indexed) ...[
            if (i > 0) const Divider(height: 1, color: AppColors.line),
            Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                children: [
                  Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: AppColors.brandSoft,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Center(child: AppIcon('door', size: 19)),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          r.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppText.body(14.5, weight: FontWeight.w700),
                        ),
                        Text(
                          r.kind,
                          style: AppText.body(12.5, color: AppColors.ink2),
                        ),
                      ],
                    ),
                  ),
                  FxIconButton(
                    icon: 'edit',
                    size: 36,
                    tooltip: 'Modifier ${r.name}',
                    onPressed: () => showRoomSheet(context, p, room: r),
                  ),
                  const SizedBox(width: 4),
                  FxIconButton(
                    icon: 'trash',
                    size: 36,
                    tooltip: 'Supprimer ${r.name}',
                    onPressed: () => _deleteRoom(context, p, r),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}
