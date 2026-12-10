import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:bloc_concurrency/bloc_concurrency.dart';

import '../../../../core/error/failure.dart';
import '../../../../core/result/result.dart';
import '../../../notifications/presentation/bloc/notifications_bloc.dart'
    show LoadStatus;
import '../../domain/entities/stats_data.dart';
import '../../domain/usecases/get_stats.dart';

sealed class StatsEvent extends Equatable {
  const StatsEvent();
  @override
  List<Object?> get props => [];
}

final class StatsRequested extends StatsEvent {
  const StatsRequested(this.days) : start = null, end = null, all = false;
  const StatsRequested.range(this.start, this.end) : days = 7, all = false;
  const StatsRequested.all() : days = 7, start = null, end = null, all = true;
  final int days;
  final DateTime? start, end;
  final bool all;
  @override
  List<Object?> get props => [days, start, end, all];
}

final class StatsState extends Equatable {
  const StatsState({
    this.status = LoadStatus.initial,
    this.days = 7,
    this.data,
    this.failure,
    this.start,
    this.end,
    this.all = false,
  });

  final LoadStatus status;
  final int days;
  final StatsData? data;
  final Failure? failure;
  final DateTime? start, end;
  final bool all;

  @override
  List<Object?> get props => [status, days, data, failure, start, end, all];
}

class StatsBloc extends Bloc<StatsEvent, StatsState> {
  StatsBloc(this._getStats) : super(const StatsState()) {
    on<StatsRequested>(_onRequested, transformer: restartable());
  }

  final GetStats _getStats;

  Future<void> _onRequested(StatsRequested e, Emitter<StatsState> emit) async {
    emit(
      StatsState(
        status: LoadStatus.loading,
        days: e.days,
        data: state.data,
        start: e.start,
        end: e.end,
        all: e.all,
      ),
    );
    switch (await (e.all || e.start != null
        ? _getStats.period(start: e.start, end: e.end)
        : _getStats(days: e.days))) {
      case Ok(:final value):
        emit(
          StatsState(
            status: LoadStatus.loaded,
            days: e.days,
            data: value,
            start: e.start,
            end: e.end,
            all: e.all,
          ),
        );
      case Err(:final failure):
        emit(
          StatsState(
            status: LoadStatus.failure,
            days: e.days,
            failure: failure,
            start: e.start,
            end: e.end,
            all: e.all,
          ),
        );
    }
  }
}
