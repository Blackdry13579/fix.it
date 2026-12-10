import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/bloc/notice.dart';
import '../../../../core/error/failure.dart';
import '../../../../core/error/failure_text.dart';
import '../../../../core/result/result.dart';
import '../../../../core/utils/format.dart';
import '../../../notifications/presentation/bloc/notifications_bloc.dart'
    show LoadStatus;
import '../../domain/entities/technician.dart';
import '../../domain/usecases/technicians_usecases.dart';

sealed class TechniciansEvent extends Equatable {
  const TechniciansEvent();
  @override
  List<Object?> get props => [];
}

/// Recharge la liste des techniciens et celle des comptes (page « rôles »).
final class TechniciansRequested extends TechniciansEvent {
  const TechniciansRequested();
}

final class TechnicianOpened extends TechniciansEvent {
  const TechnicianOpened(this.id);
  final String id;
  @override
  List<Object?> get props => [id];
}

final class TechnicianCreated extends TechniciansEvent {
  const TechnicianCreated({
    required this.name,
    required this.email,
    required this.specialties,
  });
  final String name;
  final String email;
  final List<String> specialties;
  @override
  List<Object?> get props => [name, email, specialties];
}

final class UserRoleChanged extends TechniciansEvent {
  const UserRoleChanged({
    required this.userId,
    required this.userName,
    required this.role,
  });
  final String userId;
  final String userName;

  /// "technician" ou "reporter".
  final String role;
  @override
  List<Object?> get props => [userId, userName, role];
}

final class TechniciansReset extends TechniciansEvent {
  const TechniciansReset();
}

final class TechniciansState extends Equatable {
  const TechniciansState({
    this.status = LoadStatus.initial,
    this.technicians = const [],
    this.people = const [],
    this.detail,
    this.detailStatus = LoadStatus.initial,
    this.created,
    this.notice,
    this.roleChangedSeq = 0,
    this.fieldErrors = const {},
  });

  final LoadStatus status;
  final List<Technician> technicians;
  final List<Technician> people;
  final TechnicianDetail? detail;
  final LoadStatus detailStatus;

  /// Le technicien qu'on vient de créer (la page affiche la fenêtre « Technicien créé »).
  final Technician? created;
  final Notice? notice;
  final int roleChangedSeq;
  final Map<String, String> fieldErrors;

  @override
  List<Object?> get props => [
    status,
    technicians,
    people,
    detail,
    detailStatus,
    created,
    notice,
    roleChangedSeq,
    fieldErrors,
  ];
}

class TechniciansBloc extends Bloc<TechniciansEvent, TechniciansState> {
  TechniciansBloc({
    required GetTechnicians getTechnicians,
    required GetPeople getPeople,
    required GetTechnicianDetail getDetail,
    required CreateTechnician createTechnician,
    required ChangeUserRole changeUserRole,
  }) : _getTechnicians = getTechnicians,
       _getPeople = getPeople,
       _getDetail = getDetail,
       _create = createTechnician,
       _changeRole = changeUserRole,
       super(const TechniciansState()) {
    on<TechniciansRequested>(_onRequested);
    on<TechnicianOpened>(_onOpened);
    on<TechnicianCreated>(_onCreated);
    on<UserRoleChanged>(_onRoleChanged);
    on<TechniciansReset>((e, emit) => emit(const TechniciansState()));
  }

  final GetTechnicians _getTechnicians;
  final GetPeople _getPeople;
  final GetTechnicianDetail _getDetail;
  final CreateTechnician _create;
  final ChangeUserRole _changeRole;
  final _notices = NoticeCounter();

  TechniciansState _copy({
    LoadStatus? status,
    List<Technician>? technicians,
    List<Technician>? people,
    TechnicianDetail? detail,
    LoadStatus? detailStatus,
    Technician? created,
    Notice? notice,
    int? roleChangedSeq,
    Map<String, String>? fieldErrors,
  }) => TechniciansState(
    status: status ?? state.status,
    technicians: technicians ?? state.technicians,
    people: people ?? state.people,
    detail: detail ?? state.detail,
    detailStatus: detailStatus ?? state.detailStatus,
    created: created,
    notice: notice,
    roleChangedSeq: roleChangedSeq ?? state.roleChangedSeq,
    fieldErrors: fieldErrors ?? const {},
  );

  Future<void> _onRequested(
    TechniciansRequested e,
    Emitter<TechniciansState> emit,
  ) async {
    if (state.technicians.isEmpty) emit(_copy(status: LoadStatus.loading));
    final techs = await _getTechnicians();
    final people = await _getPeople();
    emit(
      _copy(
        status: techs is Ok<List<Technician>>
            ? LoadStatus.loaded
            : LoadStatus.failure,
        technicians: techs is Ok<List<Technician>> ? techs.value : null,
        people: people is Ok<List<Technician>> ? people.value : null,
      ),
    );
  }

  Future<void> _onOpened(
    TechnicianOpened e,
    Emitter<TechniciansState> emit,
  ) async {
    emit(
      TechniciansState(
        status: state.status,
        technicians: state.technicians,
        people: state.people,
        detailStatus: LoadStatus.loading,
        roleChangedSeq: state.roleChangedSeq,
      ),
    );
    switch (await _getDetail(e.id)) {
      case Ok(:final value):
        emit(_copy(detail: value, detailStatus: LoadStatus.loaded));
      case Err():
        emit(_copy(detailStatus: LoadStatus.failure));
    }
  }

  Future<void> _onCreated(
    TechnicianCreated e,
    Emitter<TechniciansState> emit,
  ) async {
    final errors = <String, String>{};
    if (e.name.trim().length < 3) errors['name'] = 'Entrez le nom complet.';
    if (!isValidEmail(e.email)) {
      errors['email'] = 'Entrez une adresse e-mail valide.';
    }
    if (e.specialties.isEmpty) {
      errors['specialties'] = 'Choisissez au moins une spécialité.';
    }
    if (errors.isNotEmpty) {
      return emit(
        _copy(
          fieldErrors: errors,
          notice: _notices.make('Corrigez les champs en rouge'),
        ),
      );
    }
    switch (await _create(
      name: e.name.trim(),
      email: e.email.trim().toLowerCase(),
      specialties: e.specialties,
    )) {
      case Ok(:final value):
        emit(_copy(created: value));
        add(const TechniciansRequested());
      case Err(:final failure):
        final msg = failureText(failure);
        final errors = switch (failure) {
          ValidationFailure(:final fieldErrors) when fieldErrors.isNotEmpty =>
            fieldErrors,
          ConflictFailure() => {'email': msg},
          _ => <String, String>{},
        };
        emit(
          _copy(
            fieldErrors: errors,
            notice: _notices.make(
              errors.isEmpty ? msg : 'Corrigez les champs en rouge',
            ),
          ),
        );
    }
  }

  Future<void> _onRoleChanged(
    UserRoleChanged e,
    Emitter<TechniciansState> emit,
  ) async {
    switch (await _changeRole(userId: e.userId, role: e.role)) {
      case Ok():
        final promoted = e.role == 'technician';
        emit(
          _copy(
            notice: _notices.make(
              promoted
                  ? '${firstName(e.userName)} est maintenant technicien'
                  : 'Rôle retiré',
            ),
            roleChangedSeq: state.roleChangedSeq + 1,
          ),
        );
        add(const TechniciansRequested());
      case Err(:final failure):
        emit(_copy(notice: _notices.make(failureText(failure))));
    }
  }
}
