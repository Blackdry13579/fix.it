import 'package:equatable/equatable.dart';
import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/bloc/notice.dart';
import '../../../../core/error/failure.dart';
import '../../../../core/error/failure_text.dart';
import '../../../../core/result/result.dart';
import '../../domain/entities/ticket.dart';
import '../../domain/usecases/tickets_usecases.dart';

sealed class TicketDetailEvent extends Equatable {
  const TicketDetailEvent();
  @override
  List<Object?> get props => [];
}

final class TicketDetailRequested extends TicketDetailEvent {
  const TicketDetailRequested();
}

final class TicketCommented extends TicketDetailEvent {
  const TicketCommented(this.text);
  final String text;
  @override
  List<Object?> get props => [text];
}

final class TicketPlusOned extends TicketDetailEvent {
  const TicketPlusOned();
}

final class TicketAssigned extends TicketDetailEvent {
  const TicketAssigned(this.technicianId);
  final String technicianId;
  @override
  List<Object?> get props => [technicianId];
}

final class TicketStarted extends TicketDetailEvent {
  const TicketStarted();
}

final class TicketClosed extends TicketDetailEvent {
  const TicketClosed(this.note);
  final String note;
  @override
  List<Object?> get props => [note];
}

final class TicketBlocked extends TicketDetailEvent {
  const TicketBlocked({required this.reason, required this.note});
  final String reason;
  final String note;
  @override
  List<Object?> get props => [reason, note];
}

final class TicketUnblocked extends TicketDetailEvent {
  const TicketUnblocked();
}

final class BlockMessageSent extends TicketDetailEvent {
  const BlockMessageSent(this.text);
  final String text;
  @override
  List<Object?> get props => [text];
}

/// Ce qui vient de réussir : la page choisit la fenêtre ou le message à montrer.
enum DetailAction {
  commented,
  plusOned,
  assigned,
  started,
  closed,
  blocked,
  unblocked,
  blockMessage,
}

enum DetailStatus { loading, loaded, failure }

final class TicketDetailState extends Equatable {
  const TicketDetailState({
    this.status = DetailStatus.loading,
    this.ticket,
    this.busy = false,
    this.failure,
    this.notice,
    this.done,
    this.doneSeq = 0,
    this.optimistic = false,
  });

  final DetailStatus status;
  final Ticket? ticket;
  final bool busy;
  final Failure? failure;
  final Notice? notice;

  /// Dernière action réussie, et un compteur pour la distinguer de la précédente.
  final DetailAction? done;
  final int doneSeq;

  /// Vrai pendant une mise à jour optimiste, avant la réponse du serveur.
  final bool optimistic;

  @override
  List<Object?> get props => [
    status,
    ticket,
    busy,
    failure,
    notice,
    done,
    doneSeq,
    optimistic,
  ];
}

class TicketDetailBloc extends Bloc<TicketDetailEvent, TicketDetailState> {
  TicketDetailBloc({
    required this.ticketId,
    required GetTicket getTicket,
    required AddComment addComment,
    required AddPlusOne addPlusOne,
    required AssignTicket assignTicket,
    required StartTicket startTicket,
    required CloseTicket closeTicket,
    required BlockTicket blockTicket,
    required UnblockTicket unblockTicket,
    required AddBlockMessage addBlockMessage,
  }) : _get = getTicket,
       _comment = addComment,
       _plusOne = addPlusOne,
       _assign = assignTicket,
       _start = startTicket,
       _close = closeTicket,
       _block = blockTicket,
       _unblock = unblockTicket,
       _blockMessage = addBlockMessage,
       super(const TicketDetailState()) {
    on<TicketDetailRequested>(_onRequested);
    on<TicketCommented>((e, emit) async {
      if (e.text.trim().isEmpty) return emit(_notice('Écrivez un message'));
      await _run(
        emit,
        DetailAction.commented,
        () => _comment(ticketId, e.text.trim()),
      );
    });
    on<TicketPlusOned>(_onPlusOne, transformer: droppable());
    on<TicketAssigned>(
      (e, emit) => _run(
        emit,
        DetailAction.assigned,
        () => _assign(ticketId, e.technicianId),
      ),
    );
    on<TicketStarted>(
      (e, emit) => _run(emit, DetailAction.started, () => _start(ticketId)),
    );
    on<TicketClosed>((e, emit) async {
      if (e.note.trim().isEmpty) {
        return emit(_notice('Indiquez ce que vous avez fait'));
      }
      await _run(
        emit,
        DetailAction.closed,
        () => _close(ticketId, e.note.trim()),
      );
    });
    on<TicketBlocked>((e, emit) async {
      if (e.reason.isEmpty) return emit(_notice('Choisissez une raison'));
      if (e.note.trim().isEmpty) {
        return emit(_notice('Ajoutez une explication'));
      }
      await _run(
        emit,
        DetailAction.blocked,
        () => _block(ticketId, reason: e.reason, note: e.note.trim()),
      );
    });
    on<TicketUnblocked>(
      (e, emit) => _run(emit, DetailAction.unblocked, () => _unblock(ticketId)),
    );
    on<BlockMessageSent>((e, emit) async {
      if (e.text.trim().isEmpty) return emit(_notice('Écrivez un message'));
      await _run(
        emit,
        DetailAction.blockMessage,
        () => _blockMessage(ticketId, e.text.trim()),
      );
    });
  }

  final String ticketId;
  final GetTicket _get;
  final AddComment _comment;
  final AddPlusOne _plusOne;
  final AssignTicket _assign;
  final StartTicket _start;
  final CloseTicket _close;
  final BlockTicket _block;
  final UnblockTicket _unblock;
  final AddBlockMessage _blockMessage;
  final _notices = NoticeCounter();
  int _requestGeneration = 0;

  TicketDetailState _notice(String text) => TicketDetailState(
    status: DetailStatus.loaded,
    ticket: state.ticket,
    notice: _notices.make(text),
    done: state.done,
    doneSeq: state.doneSeq,
  );

  Future<void> _onRequested(
    TicketDetailRequested e,
    Emitter<TicketDetailState> emit,
  ) async {
    if (state.busy) return;
    final generation = ++_requestGeneration;
    if (state.ticket == null) emit(const TicketDetailState());
    final result = await _get(ticketId);
    if (generation != _requestGeneration) return;
    switch (result) {
      case Ok(:final value):
        emit(
          TicketDetailState(
            status: DetailStatus.loaded,
            ticket: value,
            done: state.done,
            doneSeq: state.doneSeq,
          ),
        );
      case Err(:final failure):
        emit(
          TicketDetailState(
            status: DetailStatus.failure,
            ticket: state.ticket,
            failure: failure,
          ),
        );
    }
  }

  Future<void> _onPlusOne(
    TicketPlusOned event,
    Emitter<TicketDetailState> emit,
  ) async {
    final previous = state.ticket;
    if (state.busy || previous == null) return;
    _requestGeneration++;
    emit(
      TicketDetailState(
        status: DetailStatus.loaded,
        ticket: previous.copyWith(duplicateCount: previous.duplicateCount + 1),
        busy: true,
        optimistic: true,
        done: state.done,
        doneSeq: state.doneSeq,
      ),
    );
    switch (await _plusOne(ticketId)) {
      case Ok(:final value):
        emit(
          TicketDetailState(
            status: DetailStatus.loaded,
            ticket: value,
            done: DetailAction.plusOned,
            doneSeq: state.doneSeq + 1,
          ),
        );
      case Err(:final failure):
        emit(
          TicketDetailState(
            status: DetailStatus.loaded,
            ticket: previous,
            notice: _notices.make(failureText(failure)),
            done: state.done,
            doneSeq: state.doneSeq,
          ),
        );
    }
  }

  Future<void> _run(
    Emitter<TicketDetailState> emit,
    DetailAction action,
    Future<Result<Ticket>> Function() call,
  ) async {
    if (state.busy) return;
    _requestGeneration++;
    emit(
      TicketDetailState(
        status: DetailStatus.loaded,
        ticket: state.ticket,
        busy: true,
        done: state.done,
        doneSeq: state.doneSeq,
      ),
    );
    switch (await call()) {
      case Ok(:final value):
        emit(
          TicketDetailState(
            status: DetailStatus.loaded,
            ticket: value,
            done: action,
            doneSeq: state.doneSeq + 1,
          ),
        );
      case Err(:final failure):
        emit(
          TicketDetailState(
            status: DetailStatus.loaded,
            ticket: state.ticket,
            notice: _notices.make(failureText(failure)),
            done: state.done,
            doneSeq: state.doneSeq,
          ),
        );
    }
  }
}
