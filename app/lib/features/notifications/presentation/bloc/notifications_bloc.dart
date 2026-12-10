import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/bloc/notice.dart';
import '../../../../core/error/failure.dart';
import '../../../../core/error/failure_text.dart';
import '../../../../core/result/result.dart';
import '../../domain/entities/app_notification.dart';
import '../../domain/usecases/notifications_usecases.dart';

sealed class NotificationsEvent extends Equatable {
  const NotificationsEvent();
  @override
  List<Object?> get props => [];
}

final class NotificationsRequested extends NotificationsEvent {
  const NotificationsRequested();
}

final class NotificationOpened extends NotificationsEvent {
  const NotificationOpened(this.id);
  final String id;
  @override
  List<Object?> get props => [id];
}

final class NotificationsAllRead extends NotificationsEvent {
  const NotificationsAllRead();
}

/// À la déconnexion : on vide tout.
final class NotificationsReset extends NotificationsEvent {
  const NotificationsReset();
}

enum LoadStatus { initial, loading, loaded, failure }

final class NotificationsState extends Equatable {
  const NotificationsState({
    this.status = LoadStatus.initial,
    this.items = const [],
    this.failure,
    this.notice,
  });

  final LoadStatus status;
  final List<AppNotification> items;
  final Failure? failure;
  final Notice? notice;

  int get unreadCount => items.where((n) => n.unread).length;

  @override
  List<Object?> get props => [status, items, failure, notice];
}

class NotificationsBloc extends Bloc<NotificationsEvent, NotificationsState> {
  NotificationsBloc({
    required GetNotifications getNotifications,
    required MarkNotificationRead markRead,
    required MarkAllNotificationsRead markAllRead,
  }) : _get = getNotifications,
       _markRead = markRead,
       _markAllRead = markAllRead,
       super(const NotificationsState()) {
    on<NotificationsRequested>(_onRequested);
    on<NotificationOpened>(_onOpened);
    on<NotificationsAllRead>(_onAllRead);
    on<NotificationsReset>((e, emit) {
      _generation++;
      _version++;
      _mutationTail = Future<void>.value();
      emit(const NotificationsState());
    });
  }

  final GetNotifications _get;
  final MarkNotificationRead _markRead;
  final MarkAllNotificationsRead _markAllRead;
  final _notices = NoticeCounter();
  Future<void> _mutationTail = Future<void>.value();
  int _generation = 0;
  int _version = 0;
  final Map<int, int> _pending = {};

  Future<void> _onRequested(
    NotificationsRequested e,
    Emitter<NotificationsState> emit,
  ) async {
    if ((_pending[_generation] ?? 0) > 0) return;
    final generation = _generation;
    final version = ++_version;
    if (state.items.isEmpty) {
      emit(const NotificationsState(status: LoadStatus.loading));
    }
    final result = await _get();
    if (generation != _generation || version != _version) return;
    switch (result) {
      case Ok(:final value):
        emit(NotificationsState(status: LoadStatus.loaded, items: value));
      case Err(:final failure):
        emit(
          NotificationsState(
            status: LoadStatus.failure,
            items: state.items,
            failure: failure,
          ),
        );
    }
  }

  Future<void> _onOpened(
    NotificationOpened e,
    Emitter<NotificationsState> emit,
  ) => _mutate(emit, id: e.id);

  Future<void> _onAllRead(
    NotificationsAllRead e,
    Emitter<NotificationsState> emit,
  ) => _mutate(emit);

  Future<void> _mutate(Emitter<NotificationsState> emit, {String? id}) async {
    final generation = _generation;
    _pending[generation] = (_pending[generation] ?? 0) + 1;
    _version++; // Une ancienne lecture réseau ne doit pas écraser l'action.
    final operation = _mutationTail.then((_) async {
      if (generation != _generation) return;
      final changed = {
        for (final n in state.items)
          if (n.unread && (id == null || n.id == id)) n.id,
      };
      if (changed.isEmpty) return;
      emit(
        NotificationsState(
          status: state.status,
          items: [
            for (final n in state.items)
              changed.contains(n.id) ? n.copyWith(unread: false) : n,
          ],
        ),
      );
      final result = id == null ? await _markAllRead() : await _markRead(id);
      if (generation != _generation) return;
      if (result case Err(:final failure)) {
        emit(
          NotificationsState(
            status: state.status,
            items: [
              for (final n in state.items)
                changed.contains(n.id) ? n.copyWith(unread: true) : n,
            ],
            notice: _notices.make(failureText(failure)),
          ),
        );
      }
    });
    _mutationTail = operation.then<void>(
      (_) {},
      onError: (Object _, StackTrace __) {},
    );
    try {
      await operation;
    } finally {
      final remaining = (_pending[generation] ?? 1) - 1;
      if (remaining == 0) {
        _pending.remove(generation);
      } else {
        _pending[generation] = remaining;
      }
    }
  }
}
