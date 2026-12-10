import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/widgets/fx_button.dart';
import '../../../../core/widgets/fx_chip.dart';
import '../../../../core/widgets/fx_field.dart';
import '../../../../core/widgets/fx_overlays.dart';
import '../../domain/entities/place.dart';
import '../bloc/places_bloc.dart';

Future<void> showRoomSheet(BuildContext context, Place place, {Room? room}) {
  final bloc = context.read<PlacesBloc>();
  return showFxSheet<void>(
    context,
    builder: (_) => BlocProvider.value(
      value: bloc,
      child: _RoomSheet(place: place, room: room),
    ),
  );
}

class _RoomSheet extends StatefulWidget {
  const _RoomSheet({required this.place, this.room});

  final Place place;
  final Room? room;

  @override
  State<_RoomSheet> createState() => _RoomSheetState();
}

class _RoomSheetState extends State<_RoomSheet> {
  late final _name = TextEditingController(text: widget.room?.name ?? '');
  late String _kind = widget.room?.kind ?? kRoomKinds.first;
  bool _pending = false;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final edit = widget.room != null;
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
            edit ? 'Modifier la salle' : 'Nouvelle salle',
            subtitle: 'Dans : ${widget.place.name}',
          ),
          const FieldLabel('Nom de la salle ou de l’endroit'),
          FxField(
            compact: true,
            hint: 'Ex. Salle B12',
            controller: _name,
            autofocus: true,
            semanticLabel: 'Nom de la salle',
          ),
          const FieldLabel('Type'),
          FxChipWrap(
            chips: [
              for (final k in kRoomKinds)
                FxChip(
                  label: k,
                  selected: _kind == k,
                  onTap: () => setState(() => _kind = k),
                ),
            ],
          ),
          const SizedBox(height: 18),
          FxButton(
            label: edit ? 'Enregistrer' : 'Ajouter la salle',
            expand: true,
            onPressed: () {
              _pending = true;
              context.read<PlacesBloc>().add(
                RoomSaved(
                  placeId: widget.place.id,
                  roomId: widget.room?.id,
                  name: _name.text,
                  kind: _kind,
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}
