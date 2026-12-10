import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/bloc/notice.dart';
import '../../../../core/error/failure_text.dart';
import '../../../../core/error/failure.dart';
import '../../../../core/location/location_service.dart';
import '../../../../core/result/result.dart';
import '../../../places/domain/usecases/places_usecases.dart';
import '../../domain/entities/photo_attachment.dart';
import '../../domain/entities/ticket.dart';
import '../../domain/usecases/tickets_usecases.dart';
import '../../domain/usecases/upload_photo.dart';

// ------------------------------------------------------------------ événements
sealed class ReportEvent extends Equatable {
  const ReportEvent();
  @override
  List<Object?> get props => [];
}

final class ReportLocateRequested extends ReportEvent {
  const ReportLocateRequested();
}

final class ReportPlaceSelected extends ReportEvent {
  const ReportPlaceSelected({required this.id, required this.name});
  final String id;
  final String name;
  @override
  List<Object?> get props => [id, name];
}

final class ReportRoomSelected extends ReportEvent {
  const ReportRoomSelected(this.room);
  final String room;
  @override
  List<Object?> get props => [room];
}

final class ReportManualPlaceRequested extends ReportEvent {
  const ReportManualPlaceRequested();
}

final class ReportCategorySelected extends ReportEvent {
  const ReportCategorySelected({required this.id, required this.isOther});
  final String id;
  final bool isOther;
  @override
  List<Object?> get props => [id, isOther];
}

final class ReportOtherChanged extends ReportEvent {
  const ReportOtherChanged(this.text);
  final String text;
  @override
  List<Object?> get props => [text];
}

final class ReportTitleChanged extends ReportEvent {
  const ReportTitleChanged(this.text);
  final String text;
  @override
  List<Object?> get props => [text];
}

final class ReportDescriptionChanged extends ReportEvent {
  const ReportDescriptionChanged(this.text);
  final String text;
  @override
  List<Object?> get props => [text];
}

/// Photo choisie sur l'appareil : upload immédiat, aperçu pendant l'envoi.
final class ReportPhotoPicked extends ReportEvent {
  const ReportPhotoPicked(this.photo);
  final PhotoAttachment photo;
  @override
  List<Object?> get props => [photo];
}

final class ReportPhotoRemoved extends ReportEvent {
  const ReportPhotoRemoved(this.index);
  final int index;
  @override
  List<Object?> get props => [index];
}

final class ReportNextPressed extends ReportEvent {
  const ReportNextPressed();
}

final class ReportBackPressed extends ReportEvent {
  const ReportBackPressed();
}

final class ReportDuplicateIgnored extends ReportEvent {
  const ReportDuplicateIgnored();
}

final class ReportPlusOnePressed extends ReportEvent {
  const ReportPlusOnePressed(this.ticketId);
  final String ticketId;
  @override
  List<Object?> get props => [ticketId];
}

final class ReportSubmitted extends ReportEvent {
  const ReportSubmitted();
}

// ------------------------------------------------------------------ état
enum GeoStatus { idle, loading, done }

const _unset = Object();

final class ReportState extends Equatable {
  const ReportState({
    this.step = 1,
    this.geoStatus = GeoStatus.idle,
    this.latitude,
    this.longitude,
    this.accuracy = 0,
    this.placeId,
    this.placeName,
    this.autoPlace = false,
    this.manualPlace = false,
    this.room,
    this.categoryId,
    this.categoryIsOther = false,
    this.otherCategory = '',
    this.title = '',
    this.description = '',
    this.photos = const [],
    this.ignoreDuplicate = false,
    this.duplicate,
    this.checkingDuplicate = false,
    this.submitting = false,
    this.created,
    this.plusOneTicketId,
    this.notice,
    this.invalidField,
    this.fieldErrors = const {},
  });

  final int step;
  final GeoStatus geoStatus;
  final double? latitude;
  final double? longitude;
  final int accuracy;
  final String? placeId;
  final String? placeName;

  /// Le lieu a été trouvé par la position (et non choisi à la main).
  final bool autoPlace;
  final bool manualPlace;
  final String? room;
  final String? categoryId;
  final bool categoryIsOther;
  final String otherCategory;
  final String title;
  final String description;

  /// 3 photos maximum, chacune avec son état d'envoi.
  final List<PhotoAttachment> photos;

  bool get hasPhoto => photos.any((p) => p.isUploaded);
  bool get uploadingPhoto => photos.any((p) => p.uploading);
  List<String> get photoUrls => [
    for (final p in photos)
      if (p.isUploaded) p.url,
  ];
  final bool ignoreDuplicate;

  /// Une panne semblable déjà signalée (étape 3).
  final Ticket? duplicate;
  final bool checkingDuplicate;
  final bool submitting;

  /// Le signalement créé : la page affiche l'écran de succès.
  final Ticket? created;

  /// « C'est le même problème » : la page ouvre cette panne.
  final String? plusOneTicketId;
  final Notice? notice;

  /// Champ à faire trembler : "other" ou "title".
  final String? invalidField;
  final Map<String, String> fieldErrors;

  bool get hasPosition => geoStatus == GeoStatus.done;

  ReportState copyWith({
    int? step,
    GeoStatus? geoStatus,
    Object? latitude = _unset,
    Object? longitude = _unset,
    int? accuracy,
    Object? placeId = _unset,
    Object? placeName = _unset,
    bool? autoPlace,
    bool? manualPlace,
    Object? room = _unset,
    Object? categoryId = _unset,
    bool? categoryIsOther,
    String? otherCategory,
    String? title,
    String? description,
    Object? photos = _unset,
    bool? ignoreDuplicate,
    Object? duplicate = _unset,
    bool? checkingDuplicate,
    bool? submitting,
    Object? created = _unset,
    Object? plusOneTicketId = _unset,
    Object? notice = _unset,
    Object? invalidField = _unset,
    Map<String, String>? fieldErrors,
  }) {
    return ReportState(
      step: step ?? this.step,
      geoStatus: geoStatus ?? this.geoStatus,
      latitude: identical(latitude, _unset)
          ? this.latitude
          : latitude as double?,
      longitude: identical(longitude, _unset)
          ? this.longitude
          : longitude as double?,
      accuracy: accuracy ?? this.accuracy,
      placeId: identical(placeId, _unset) ? this.placeId : placeId as String?,
      placeName: identical(placeName, _unset)
          ? this.placeName
          : placeName as String?,
      autoPlace: autoPlace ?? this.autoPlace,
      manualPlace: manualPlace ?? this.manualPlace,
      room: identical(room, _unset) ? this.room : room as String?,
      categoryId: identical(categoryId, _unset)
          ? this.categoryId
          : categoryId as String?,
      categoryIsOther: categoryIsOther ?? this.categoryIsOther,
      otherCategory: otherCategory ?? this.otherCategory,
      title: title ?? this.title,
      description: description ?? this.description,
      photos: identical(photos, _unset)
          ? this.photos
          : photos as List<PhotoAttachment>,
      ignoreDuplicate: ignoreDuplicate ?? this.ignoreDuplicate,
      duplicate: identical(duplicate, _unset)
          ? this.duplicate
          : duplicate as Ticket?,
      checkingDuplicate: checkingDuplicate ?? this.checkingDuplicate,
      submitting: submitting ?? this.submitting,
      created: identical(created, _unset) ? this.created : created as Ticket?,
      plusOneTicketId: identical(plusOneTicketId, _unset)
          ? this.plusOneTicketId
          : plusOneTicketId as String?,
      notice: identical(notice, _unset) ? this.notice : notice as Notice?,
      invalidField: identical(invalidField, _unset)
          ? this.invalidField
          : invalidField as String?,
      fieldErrors: fieldErrors ?? this.fieldErrors,
    );
  }

  @override
  List<Object?> get props => [
    step,
    geoStatus,
    latitude,
    longitude,
    accuracy,
    placeId,
    placeName,
    autoPlace,
    manualPlace,
    room,
    categoryId,
    categoryIsOther,
    otherCategory,
    title,
    description,
    photos,
    ignoreDuplicate,
    duplicate,
    checkingDuplicate,
    submitting,
    created,
    plusOneTicketId,
    notice,
    invalidField,
    fieldErrors,
  ];
}

// ------------------------------------------------------------------ bloc
class ReportBloc extends Bloc<ReportEvent, ReportState> {
  ReportBloc({
    required LocationService locationService,
    required FindNearestPlace findNearestPlace,
    required FindDuplicates findDuplicates,
    required AddPlusOne addPlusOne,
    required UploadPhoto uploadPhoto,
    required CreateTicket createTicket,
  }) : _location = locationService,
       _nearest = findNearestPlace,
       _duplicates = findDuplicates,
       _plusOne = addPlusOne,
       _upload = uploadPhoto,
       _create = createTicket,
       super(const ReportState()) {
    on<ReportLocateRequested>(_onLocate);
    on<ReportPlaceSelected>(
      (e, emit) => emit(
        state.copyWith(
          placeId: e.id,
          placeName: e.name,
          room: null,
          autoPlace: false,
          ignoreDuplicate: false,
          duplicate: null,
          fieldErrors: {...state.fieldErrors}..remove('placeId'),
        ),
      ),
    );
    on<ReportRoomSelected>((e, emit) => emit(state.copyWith(room: e.room)));
    on<ReportManualPlaceRequested>(
      (e, emit) => emit(state.copyWith(manualPlace: true)),
    );
    on<ReportCategorySelected>(
      (e, emit) => emit(
        state.copyWith(
          categoryId: e.id,
          categoryIsOther: e.isOther,
          otherCategory: e.isOther ? state.otherCategory : '',
          ignoreDuplicate: false,
          duplicate: null,
          fieldErrors: {...state.fieldErrors}..remove('categoryId'),
        ),
      ),
    );
    on<ReportOtherChanged>(
      (e, emit) => emit(
        state.copyWith(
          otherCategory: e.text,
          invalidField: null,
          fieldErrors: {...state.fieldErrors}..remove('otherCategory'),
        ),
      ),
    );
    on<ReportTitleChanged>(
      (e, emit) => emit(
        state.copyWith(
          title: e.text,
          invalidField: null,
          fieldErrors: {...state.fieldErrors}..remove('title'),
        ),
      ),
    );
    on<ReportDescriptionChanged>(
      (e, emit) => emit(
        state.copyWith(
          description: e.text,
          fieldErrors: {...state.fieldErrors}..remove('description'),
        ),
      ),
    );
    on<ReportPhotoPicked>(_onPhotoPicked);
    on<ReportPhotoRemoved>((e, emit) {
      if (e.index < 0 || e.index >= state.photos.length) return;
      final next = List<PhotoAttachment>.of(state.photos)..removeAt(e.index);
      emit(state.copyWith(photos: next, invalidField: null));
    });
    on<ReportNextPressed>(_onNext);
    on<ReportBackPressed>((e, emit) {
      if (state.step > 1) {
        emit(state.copyWith(step: state.step - 1, duplicate: null));
      }
    });
    on<ReportDuplicateIgnored>(
      (e, emit) => emit(state.copyWith(ignoreDuplicate: true, duplicate: null)),
    );
    on<ReportPlusOnePressed>(_onPlusOne);
    on<ReportSubmitted>(_onSubmit);
  }

  final LocationService _location;
  final FindNearestPlace _nearest;
  final FindDuplicates _duplicates;
  final AddPlusOne _plusOne;
  final UploadPhoto _upload;
  final CreateTicket _create;
  final _notices = NoticeCounter();

  Future<void> _onPhotoPicked(
    ReportPhotoPicked e,
    Emitter<ReportState> emit,
  ) async {
    if (state.photos.length >= 3) {
      return emit(
        state.copyWith(notice: _notices.make('Trois photos au maximum.')),
      );
    }
    if (state.photos.any((p) => p.name == e.photo.name)) {
      return emit(
        state.copyWith(notice: _notices.make('Cette photo est déjà ajoutée.')),
      );
    }
    final pending = e.photo.copyWith(uploading: true);
    emit(
      state.copyWith(
        photos: [...state.photos, pending],
        invalidField: null,
        fieldErrors: {...state.fieldErrors}
          ..remove('photo')
          ..remove('photos'),
      ),
    );
    switch (await _upload(e.photo)) {
      case Ok(:final value):
        final next = [
          for (final p in state.photos)
            p.name == e.photo.name
                ? p.copyWith(url: value, uploading: false)
                : p,
        ];
        emit(state.copyWith(photos: next));
      case Err(:final failure):
        final next = state.photos.where((p) => p.name != e.photo.name).toList();
        emit(
          state.copyWith(
            photos: next,
            notice: _notices.make(failureText(failure), isError: true),
          ),
        );
    }
  }

  Future<void> _onLocate(
    ReportLocateRequested e,
    Emitter<ReportState> emit,
  ) async {
    emit(state.copyWith(geoStatus: GeoStatus.loading));
    switch (await _location.currentPosition()) {
      case Err(:final failure):
        emit(
          state.copyWith(
            geoStatus: GeoStatus.idle,
            notice: _notices.make(failureText(failure), isError: true),
          ),
        );
      case Ok(:final value):
        final previousWasAutomatic = state.autoPlace;
        emit(
          state.copyWith(
            geoStatus: GeoStatus.done,
            latitude: value.latitude,
            longitude: value.longitude,
            accuracy: value.accuracy,
            placeId: previousWasAutomatic ? null : state.placeId,
            placeName: previousWasAutomatic ? null : state.placeName,
            room: previousWasAutomatic ? null : state.room,
            autoPlace: false,
          ),
        );
        // Le lieu n'est détecté que s'il n'a pas été choisi à la main.
        if (state.placeId == null || state.autoPlace) {
          final near = await _nearest(
            latitude: value.latitude,
            longitude: value.longitude,
          );
          if (near case Ok(value: final place)) {
            emit(
              state.copyWith(
                placeId: place.id,
                placeName: place.name,
                room: null,
                autoPlace: true,
                manualPlace: false,
                notice: _notices.make(
                  'Lieu proposé : ${place.name}. Vérifiez-le.',
                ),
              ),
            );
            return;
          }
        }
        emit(
          state.copyWith(
            notice: _notices.make(
              state.placeId == null
                  ? 'Position récupérée. Choisissez un lieu dans la liste.'
                  : 'Position récupérée.',
            ),
          ),
        );
    }
  }

  Future<void> _onNext(ReportNextPressed e, Emitter<ReportState> emit) async {
    if (state.step == 1) {
      if (state.placeId == null) {
        return emit(
          state.copyWith(
            notice: _notices.make('Choisissez un bâtiment pour continuer.'),
          ),
        );
      }
      return emit(state.copyWith(step: 2));
    }
    if (state.step == 2) {
      if (state.categoryId == null) {
        return emit(
          state.copyWith(notice: _notices.make('Choisissez le type de panne')),
        );
      }
      if (state.categoryIsOther && state.otherCategory.trim().isEmpty) {
        return emit(
          state.copyWith(
            notice: _notices.make('Indiquez quelle est la panne'),
            invalidField: 'other',
          ),
        );
      }
      if (state.title.trim().isEmpty) {
        return emit(
          state.copyWith(
            notice: _notices.make('Ajoutez un titre court'),
            invalidField: 'title',
          ),
        );
      }
      if (!state.hasPhoto) {
        return emit(
          state.copyWith(
            notice: _notices.make('Ajoutez une photo de la panne'),
            invalidField: 'photo',
          ),
        );
      }
      emit(state.copyWith(step: 3, checkingDuplicate: true, duplicate: null));
      final res = await _duplicates(
        categoryId: state.categoryId!,
        placeId: state.placeId!,
      );
      final first = res is Ok<List<Ticket>> && res.value.isNotEmpty
          ? res.value.first
          : null;
      emit(
        state.copyWith(
          checkingDuplicate: false,
          duplicate: state.ignoreDuplicate ? null : first,
        ),
      );
    }
  }

  Future<void> _onPlusOne(
    ReportPlusOnePressed e,
    Emitter<ReportState> emit,
  ) async {
    switch (await _plusOne(e.ticketId)) {
      case Ok():
        emit(
          state.copyWith(
            plusOneTicketId: e.ticketId,
            notice: _notices.make('Merci, votre voix est ajoutée'),
          ),
        );
      case Err(:final failure):
        emit(
          state.copyWith(
            notice: _notices.make(failureText(failure), isError: true),
          ),
        );
    }
  }

  Future<void> _onSubmit(ReportSubmitted e, Emitter<ReportState> emit) async {
    if (state.submitting) return;
    emit(state.copyWith(submitting: true));
    final draft = ReportDraft(
      title: state.title.trim(),
      description: state.description.trim(),
      categoryId: state.categoryId ?? '',
      otherCategory: state.categoryIsOther ? state.otherCategory.trim() : '',
      placeId: state.placeId ?? '',
      room: state.room ?? '',
      photos: state.photoUrls,
      latitude: state.hasPosition ? state.latitude : null,
      longitude: state.hasPosition ? state.longitude : null,
    );
    switch (await _create(draft)) {
      case Ok(:final value):
        emit(state.copyWith(submitting: false, created: value));
      case Err(:final failure):
        final errors = failure is ValidationFailure
            ? failure.fieldErrors
            : <String, String>{};
        final step = errors.containsKey('placeId')
            ? 1
            : errors.keys.any(
                (k) => {
                  'categoryId',
                  'otherCategory',
                  'title',
                  'description',
                  'photo',
                  'photos',
                }.contains(k),
              )
            ? 2
            : state.step;
        emit(
          state.copyWith(
            submitting: false,
            step: step,
            fieldErrors: errors,
            notice: _notices.make(failureText(failure), isError: true),
          ),
        );
    }
  }
}
