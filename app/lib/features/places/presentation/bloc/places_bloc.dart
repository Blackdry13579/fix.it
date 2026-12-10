import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/bloc/notice.dart';
import '../../../../core/error/failure.dart';
import '../../../../core/error/failure_text.dart';
import '../../../../core/result/result.dart';
import '../../../notifications/presentation/bloc/notifications_bloc.dart'
    show LoadStatus;
import '../../domain/entities/place.dart';
import '../../domain/usecases/places_usecases.dart';

sealed class PlacesEvent extends Equatable {
  const PlacesEvent();
  @override
  List<Object?> get props => [];
}

final class PlacesRequested extends PlacesEvent {
  const PlacesRequested();
}

final class PlaceSaved extends PlacesEvent {
  const PlaceSaved({
    this.id,
    required this.name,
    required this.kind,
    this.latitude,
    this.longitude,
  });

  /// null = nouveau lieu.
  final String? id;
  final String name;
  final String kind;
  final double? latitude;
  final double? longitude;
  @override
  List<Object?> get props => [id, name, kind, latitude, longitude];
}

final class PlaceDeleted extends PlacesEvent {
  const PlaceDeleted(this.id);
  final String id;
  @override
  List<Object?> get props => [id];
}

final class RoomSaved extends PlacesEvent {
  const RoomSaved({
    required this.placeId,
    this.roomId,
    required this.name,
    required this.kind,
  });

  final String placeId;

  /// null = nouvelle salle.
  final String? roomId;
  final String name;
  final String kind;
  @override
  List<Object?> get props => [placeId, roomId, name, kind];
}

final class RoomDeleted extends PlacesEvent {
  const RoomDeleted({required this.placeId, required this.roomId});
  final String placeId;
  final String roomId;
  @override
  List<Object?> get props => [placeId, roomId];
}

final class PlacesReset extends PlacesEvent {
  const PlacesReset();
}

final class PlacesState extends Equatable {
  const PlacesState({
    this.status = LoadStatus.initial,
    this.items = const [],
    this.failure,
    this.notice,
    this.savedSeq = 0,
    this.createdPlaceId,
    this.deletedPlaceId,
  });

  final LoadStatus status;
  final List<Place> items;
  final Failure? failure;
  final Notice? notice;
  final int savedSeq;

  /// Le lieu qu'on vient d'ajouter (la page l'ouvre).
  final String? createdPlaceId;

  /// Le lieu qu'on vient de supprimer (la page de ses salles se ferme).
  final String? deletedPlaceId;

  Place? byId(String id) {
    for (final p in items) {
      if (p.id == id) return p;
    }
    return null;
  }

  @override
  List<Object?> get props => [
    status,
    items,
    failure,
    notice,
    savedSeq,
    createdPlaceId,
    deletedPlaceId,
  ];
}

class PlacesBloc extends Bloc<PlacesEvent, PlacesState> {
  PlacesBloc({
    required GetPlaces getPlaces,
    required CreatePlace createPlace,
    required UpdatePlace updatePlace,
    required DeletePlace deletePlace,
    required AddRoom addRoom,
    required UpdateRoom updateRoom,
    required DeleteRoom deleteRoom,
  }) : _get = getPlaces,
       _create = createPlace,
       _update = updatePlace,
       _delete = deletePlace,
       _addRoom = addRoom,
       _updateRoom = updateRoom,
       _deleteRoom = deleteRoom,
       super(const PlacesState()) {
    on<PlacesRequested>(_onRequested);
    on<PlaceSaved>(_onPlaceSaved);
    on<PlaceDeleted>(_onPlaceDeleted);
    on<RoomSaved>(_onRoomSaved);
    on<RoomDeleted>(_onRoomDeleted);
    on<PlacesReset>((e, emit) => emit(const PlacesState()));
  }

  final GetPlaces _get;
  final CreatePlace _create;
  final UpdatePlace _update;
  final DeletePlace _delete;
  final AddRoom _addRoom;
  final UpdateRoom _updateRoom;
  final DeleteRoom _deleteRoom;
  final _notices = NoticeCounter();

  Future<void> _onRequested(
    PlacesRequested e,
    Emitter<PlacesState> emit,
  ) async {
    if (state.items.isEmpty) {
      emit(const PlacesState(status: LoadStatus.loading));
    }
    switch (await _get()) {
      case Ok(:final value):
        emit(
          PlacesState(
            status: LoadStatus.loaded,
            items: value,
            savedSeq: state.savedSeq,
          ),
        );
      case Err(:final failure):
        emit(
          PlacesState(
            status: LoadStatus.failure,
            items: state.items,
            failure: failure,
            savedSeq: state.savedSeq,
          ),
        );
    }
  }

  PlacesState _with({
    List<Place>? items,
    Notice? notice,
    int? savedSeq,
    String? created,
    String? deleted,
  }) => PlacesState(
    status: LoadStatus.loaded,
    items: items ?? state.items,
    notice: notice,
    savedSeq: savedSeq ?? state.savedSeq,
    createdPlaceId: created,
    deletedPlaceId: deleted,
  );

  List<Place> _replace(Place p) => [
    for (final x in state.items) x.id == p.id ? p : x,
  ];

  Future<void> _onPlaceSaved(PlaceSaved e, Emitter<PlacesState> emit) async {
    final name = e.name.trim();
    if (name.isEmpty) {
      emit(_with(notice: _notices.make('Entrez le nom du lieu')));
      return;
    }
    final res = e.id == null
        ? (e.latitude == null
              ? await _create(name: name, kind: e.kind)
              : await _create(
                  name: name,
                  kind: e.kind,
                  latitude: e.latitude,
                  longitude: e.longitude,
                ))
        : (e.latitude == null
              ? await _update(id: e.id!, name: name, kind: e.kind)
              : await _update(
                  id: e.id!,
                  name: name,
                  kind: e.kind,
                  latitude: e.latitude,
                  longitude: e.longitude,
                ));
    switch (res) {
      case Ok(:final value):
        final isNew = e.id == null;
        emit(
          _with(
            items: isNew ? [...state.items, value] : _replace(value),
            notice: _notices.make(isNew ? 'Lieu ajouté' : 'Lieu modifié'),
            savedSeq: state.savedSeq + 1,
            created: isNew ? value.id : null,
          ),
        );
      case Err(:final failure):
        emit(_with(notice: _notices.make(failureText(failure))));
    }
  }

  Future<void> _onPlaceDeleted(
    PlaceDeleted e,
    Emitter<PlacesState> emit,
  ) async {
    switch (await _delete(e.id)) {
      case Ok():
        emit(
          _with(
            items: [
              for (final p in state.items)
                if (p.id != e.id) p,
            ],
            notice: _notices.make('Lieu supprimé'),
            deleted: e.id,
          ),
        );
      case Err(:final failure):
        emit(_with(notice: _notices.make(failureText(failure))));
    }
  }

  Future<void> _onRoomSaved(RoomSaved e, Emitter<PlacesState> emit) async {
    final name = e.name.trim();
    if (name.isEmpty) {
      emit(_with(notice: _notices.make('Entrez le nom de la salle')));
      return;
    }
    final res = e.roomId == null
        ? await _addRoom(placeId: e.placeId, name: name, kind: e.kind)
        : await _updateRoom(
            placeId: e.placeId,
            roomId: e.roomId!,
            name: name,
            kind: e.kind,
          );
    switch (res) {
      case Ok(:final value):
        emit(
          _with(
            items: _replace(value),
            notice: _notices.make(
              e.roomId == null ? 'Salle ajoutée' : 'Salle modifiée',
            ),
            savedSeq: state.savedSeq + 1,
          ),
        );
      case Err(:final failure):
        emit(_with(notice: _notices.make(failureText(failure))));
    }
  }

  Future<void> _onRoomDeleted(RoomDeleted e, Emitter<PlacesState> emit) async {
    switch (await _deleteRoom(placeId: e.placeId, roomId: e.roomId)) {
      case Ok():
        final place = state.byId(e.placeId);
        final next = place == null
            ? state.items
            : _replace(
                Place(
                  id: place.id,
                  name: place.name,
                  kind: place.kind,
                  rooms: [
                    for (final r in place.rooms)
                      if (r.id != e.roomId) r,
                  ],
                ),
              );
        emit(_with(items: next, notice: _notices.make('Salle supprimée')));
      case Err(:final failure):
        emit(_with(notice: _notices.make(failureText(failure))));
    }
  }
}
