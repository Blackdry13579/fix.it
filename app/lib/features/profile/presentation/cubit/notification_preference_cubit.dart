import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/result/result.dart';
import '../../domain/notification_preference_repository.dart';

class NotificationPreferenceState {
  const NotificationPreferenceState({
    this.enabled,
    this.busy = false,
    this.error,
  });
  final bool? enabled;
  final bool busy;
  final String? error;
}

class NotificationPreferenceCubit extends Cubit<NotificationPreferenceState> {
  NotificationPreferenceCubit(this.repository)
    : super(const NotificationPreferenceState());
  final NotificationPreferenceRepository repository;

  Future<void> load() async {
    emit(NotificationPreferenceState(enabled: state.enabled, busy: true));
    final result = await repository.load();
    if (isClosed) return;
    switch (result) {
      case Ok<bool>(:final value):
        emit(NotificationPreferenceState(enabled: value));
      case Err<bool>(:final failure):
        emit(
          NotificationPreferenceState(
            enabled: state.enabled,
            error: failure.message,
          ),
        );
    }
  }

  Future<void> toggle() async {
    final current = state.enabled;
    if (state.busy || current == null) return;
    emit(NotificationPreferenceState(enabled: current, busy: true));
    final result = await repository.save(!current);
    if (isClosed) return;
    switch (result) {
      case Ok<bool>(:final value):
        emit(NotificationPreferenceState(enabled: value));
      case Err<bool>(:final failure):
        emit(
          NotificationPreferenceState(enabled: current, error: failure.message),
        );
    }
  }
}
