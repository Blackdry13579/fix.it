import '../../../../core/shell/management_frame.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/icons/app_icon.dart';
import '../../../../core/location/location_service.dart';
import '../../../../core/responsive/responsive.dart';
import '../../../../core/result/result.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text.dart';
import '../../../../core/utils/format.dart';
import '../../../../core/widgets/fx_button.dart';
import '../../../../core/widgets/fx_chip.dart';
import '../../../../core/widgets/fx_field.dart';
import '../../../../core/widgets/fx_layout.dart';
import '../../../../core/widgets/fx_overlays.dart';
import '../../../../core/widgets/fx_states.dart';
import '../../../notifications/presentation/bloc/notifications_bloc.dart'
    show LoadStatus;
import '../../domain/entities/place.dart';
import '../bloc/places_bloc.dart';
import 'room_sheet.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

/// Liste des lieux que les demandeurs peuvent choisir.
class PlacesPage extends StatefulWidget {
  const PlacesPage({super.key});

  @override
  State<PlacesPage> createState() => _PlacesPageState();
}

class _PlacesPageState extends State<PlacesPage> {
  String _q = '';
  String? _selectedId;
  Future<void> _deleteRoom(Place p, Room r) async {
    final ok = await confirmDialog(
      context,
      icon: 'trash',
      title: 'Supprimer cette salle ?',
      text: '« ${r.name} » ne sera plus proposée.',
      confirmLabel: 'Supprimer',
    );
    if (ok && mounted) {
      context.read<PlacesBloc>().add(RoomDeleted(placeId: p.id, roomId: r.id));
    }
  }

  Future<void> _deletePlace(Place place) async {
    final ok = await confirmDialog(
      context,
      icon: 'trash',
      title: 'Supprimer ce lieu ?',
      text: 'Supprimer « ${place.name} » et ses salles ?',
      confirmLabel: 'Supprimer',
    );
    if (ok && mounted) context.read<PlacesBloc>().add(PlaceDeleted(place.id));
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<PlacesBloc, PlacesState>(
      // Un lieu vient d'être ajouté : on ouvre ses salles.
      listenWhen: (a, b) =>
          (b.createdPlaceId != null && a.createdPlaceId != b.createdPlaceId) ||
          (b.notice != null && a.notice != b.notice),
      listener: (context, s) {
        if (s.notice != null) showToastRoot(s.notice!.text);
        if (s.createdPlaceId != null) {
          if (context.isDesktop) {
            setState(() => _selectedId = s.createdPlaceId);
          } else {
            context.push('/places/${s.createdPlaceId}');
          }
        }
      },
      child: Scaffold(
        body: SafeArea(
          child: BlocBuilder<PlacesBloc, PlacesState>(
            builder: (context, s) {
              final q = _q.trim().toLowerCase();
              final list = [
                for (final p in s.items)
                  if (q.isEmpty || p.name.toLowerCase().contains(q)) p,
              ];
              return PageColumn(
                max: 1200,
                children: [
                  const ManagementTopBar(title: 'Bâtiments et salles'),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: FxSearchField(
                          hint: 'Rechercher...',
                          compact: true,
                          onChanged: (v) => setState(() => _q = v),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Material(
                        color: AppColors.brand,
                        borderRadius: BorderRadius.circular(12),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(12),
                          onTap: () => showPlaceSheet(context),
                          child: const SizedBox(
                            width: 43,
                            height: 43,
                            child: Icon(LucideIcons.plus, size: 21),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Bâtiments et salles',
                          style: AppText.body(13, weight: FontWeight.w700),
                        ),
                      ),
                      Text(
                        '${list.length} résultat${list.length > 1 ? 's' : ''}',
                        style: AppText.body(11, color: AppColors.mute),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  if (s.status == LoadStatus.loading && s.items.isEmpty)
                    const SkeletonCard()
                  else if (s.status == LoadStatus.failure && s.items.isEmpty)
                    ErrorState(
                      onRetry: () => context.read<PlacesBloc>().add(
                        const PlacesRequested(),
                      ),
                    )
                  else if (list.isEmpty)
                    const EmptyState(
                      title: 'Aucun lieu',
                      text: 'Ajoutez le premier avec le bouton +.',
                      icon: 'building',
                    )
                  else if (context.isDesktop)
                    _masterDetail(context, list)
                  else if (context.isWide)
                    SplitList(
                      columns: 2,
                      itemCount: list.length,
                      itemBuilder: (i) => _placeRow(context, list[i]),
                    )
                  else
                    Column(
                      children: [for (final p in list) _placeRow(context, p)],
                    ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  /// Ligne d'un lieu. Sur ordinateur elle sélectionne ; ailleurs elle ouvre
  /// la page du lieu, comme avant.
  Widget _placeRow(BuildContext context, Place p, {bool selected = false}) {
    return Column(
      children: [
        InkWell(
          onTap: context.isDesktop
              ? () => setState(() => _selectedId = p.id)
              : () => context.push('/places/${p.id}'),
          child: Container(
            color: selected ? AppColors.brandSoft : null,
            padding: EdgeInsets.symmetric(
              horizontal: context.isDesktop ? 6 : 0,
              vertical: 8,
            ),
            child: Row(
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: AppColors.brand,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(LucideIcons.building2, size: 20),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        p.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppText.body(12.5, weight: FontWeight.w700),
                      ),
                      Text(
                        '${p.rooms.length} ${plural(p.rooms.length, 'salle', 'salles')}',
                        style: AppText.body(10.5, color: AppColors.mute),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  visualDensity: VisualDensity.compact,
                  tooltip: 'Ajouter une salle',
                  onPressed: () => showRoomSheet(context, p),
                  icon: const Icon(LucideIcons.plus, size: 18),
                ),
                IconButton(
                  visualDensity: VisualDensity.compact,
                  tooltip: 'Modifier le lieu',
                  onPressed: () => showPlaceSheet(context, place: p),
                  icon: const Icon(LucideIcons.pencil, size: 17),
                ),
                IconButton(
                  visualDensity: VisualDensity.compact,
                  tooltip: 'Supprimer le lieu',
                  onPressed: () => _deletePlace(p),
                  icon: const Icon(
                    LucideIcons.trash2,
                    size: 17,
                    color: AppColors.error,
                  ),
                ),
                if (!context.isDesktop)
                  const Icon(LucideIcons.chevronRight, size: 18),
              ],
            ),
          ),
        ),
        const Divider(height: 1, color: AppColors.line),
      ],
    );
  }

  /// Ordinateur : liste de 380 px à gauche, salles du lieu sélectionné à droite.
  Widget _masterDetail(BuildContext context, List<Place> list) {
    final selected = list.firstWhere(
      (p) => p.id == _selectedId,
      orElse: () => list.first,
    );
    return Row(
      key: const ValueKey('places-master-detail'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 380,
          child: Column(
            children: [
              for (final p in list)
                _placeRow(context, p, selected: p.id == selected.id),
            ],
          ),
        ),
        const SizedBox(width: 20),
        Expanded(
          child: Column(
            key: const ValueKey('places-detail-pane'),
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      selected.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.body(15, weight: FontWeight.w700),
                    ),
                  ),
                  FxIconButton(
                    icon: 'edit',
                    tooltip: 'Modifier le lieu',
                    onPressed: () => showPlaceSheet(context, place: selected),
                  ),
                  const SizedBox(width: 6),
                  FxIconButton(
                    icon: 'plus',
                    dark: true,
                    tooltip: 'Ajouter une salle',
                    onPressed: () => showRoomSheet(context, selected),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              SubText(
                '${selected.kind} · ${selected.rooms.length} ${plural(selected.rooms.length, 'salle', 'salles')} ou endroits',
              ),
              const SizedBox(height: 12),
              if (selected.rooms.isEmpty)
                Container(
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
                )
              else
                Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: AppColors.line),
                  ),
                  child: Column(
                    children: [
                      for (final (i, r) in selected.rooms.indexed) ...[
                        if (i > 0)
                          const Divider(height: 1, color: AppColors.line),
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
                                child: const Center(
                                  child: AppIcon('door', size: 19),
                                ),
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
                                      style: AppText.body(
                                        14.5,
                                        weight: FontWeight.w700,
                                      ),
                                    ),
                                    Text(
                                      r.kind,
                                      style: AppText.body(
                                        12.5,
                                        color: AppColors.ink2,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              FxIconButton(
                                icon: 'edit',
                                size: 36,
                                tooltip: 'Modifier ${r.name}',
                                onPressed: () =>
                                    showRoomSheet(context, selected, room: r),
                              ),
                              const SizedBox(width: 4),
                              FxIconButton(
                                icon: 'trash',
                                size: 36,
                                tooltip: 'Supprimer ${r.name}',
                                onPressed: () => _deleteRoom(selected, r),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              const SizedBox(height: 16),
              FxButton(
                label: 'Supprimer ce lieu',
                icon: 'trash',
                style: FxButtonStyle.ghost,
                expand: true,
                onPressed: () => _deletePlace(selected),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Fenêtre d'ajout ou de modification d'un lieu (nom + type).
Future<void> showPlaceSheet(BuildContext context, {Place? place}) {
  final bloc = context.read<PlacesBloc>();
  return showFxSheet<void>(
    context,
    builder: (_) => BlocProvider.value(
      value: bloc,
      child: _PlaceSheet(place: place),
    ),
  );
}

class _PlaceSheet extends StatefulWidget {
  const _PlaceSheet({this.place});

  final Place? place;

  @override
  State<_PlaceSheet> createState() => _PlaceSheetState();
}

class _PlaceSheetState extends State<_PlaceSheet> {
  late final _name = TextEditingController(text: widget.place?.name ?? '');
  late String _kind = widget.place?.kind ?? kPlaceKinds.first;
  bool _pending = false;
  bool _locating = false;
  GeoPosition? _position;
  String? _locationError;

  Future<void> _useCurrentPosition() async {
    setState(() {
      _locating = true;
      _locationError = null;
    });
    final result = await sl<LocationService>().currentPosition();
    if (!mounted) return;
    setState(() {
      _locating = false;
      switch (result) {
        case Ok<GeoPosition>(:final value):
          _position = value;
        case Err<GeoPosition>(:final failure):
          _locationError = failure.message;
      }
    });
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final edit = widget.place != null;
    return MultiBlocListener(
      listeners: [
        BlocListener<PlacesBloc, PlacesState>(
          listenWhen: (a, b) => b.notice != null && a.notice != b.notice,
          listener: (context, s) {
            if (_pending) showToastRoot(s.notice!.text);
          },
        ),
        BlocListener<PlacesBloc, PlacesState>(
          listenWhen: (a, b) => a.savedSeq != b.savedSeq,
          listener: (context, s) {
            if (_pending) Navigator.of(context).pop();
          },
        ),
      ],
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SheetTitle(
            edit ? 'Modifier le lieu' : 'Nouveau lieu',
            subtitle: 'Un bâtiment, une résidence, un restaurant…',
          ),
          const FieldLabel('Nom du lieu'),
          FxField(
            compact: true,
            hint: 'Ex. Bâtiment C',
            controller: _name,
            autofocus: true,
            semanticLabel: 'Nom du lieu',
          ),
          const FieldLabel('Type'),
          FxChipWrap(
            chips: [
              for (final k in kPlaceKinds)
                FxChip(
                  label: k,
                  selected: _kind == k,
                  onTap: () => setState(() => _kind = k),
                ),
            ],
          ),
          const FieldLabel('Position du bâtiment', hint: 'facultatif'),
          Text(
            'Placez-vous près du bâtiment pour enregistrer sa position GPS.',
            style: AppText.body(12, color: AppColors.ink2),
          ),
          const SizedBox(height: 8),
          FxButton(
            label: _locating ? 'Recherche…' : 'Utiliser ma position actuelle',
            icon: 'pin',
            small: true,
            style: FxButtonStyle.ghost,
            onPressed: _locating ? null : _useCurrentPosition,
          ),
          if (_position != null)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                'Position prête · précision ±${_position!.accuracy} m',
                style: AppText.body(12, color: AppColors.ink2),
              ),
            )
          else if (widget.place?.latitude != null &&
              widget.place?.longitude != null)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                'Position GPS déjà enregistrée',
                style: AppText.body(12, color: AppColors.ink2),
              ),
            ),
          if (_locationError != null)
            Text(
              _locationError!,
              style: AppText.body(12, color: AppColors.error),
            ),
          const SizedBox(height: 18),
          FxButton(
            label: edit ? 'Enregistrer' : 'Ajouter le lieu',
            expand: true,
            onPressed: () {
              _pending = true;
              context.read<PlacesBloc>().add(
                PlaceSaved(
                  id: widget.place?.id,
                  name: _name.text,
                  kind: _kind,
                  latitude: _position?.latitude,
                  longitude: _position?.longitude,
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}
