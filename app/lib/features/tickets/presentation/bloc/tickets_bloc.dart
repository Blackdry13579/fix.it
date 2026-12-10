import 'package:stream_transform/stream_transform.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/error/failure.dart';
import '../../../../core/result/result.dart';
import '../../../notifications/presentation/bloc/notifications_bloc.dart'
    show LoadStatus;
import '../../domain/entities/ticket.dart';
import '../../domain/usecases/tickets_usecases.dart';

sealed class TicketsEvent extends Equatable {
  const TicketsEvent();
  @override
  List<Object?> get props => [];
}

/// Charge (ou recharge) toutes les pannes visibles par la personne connectée.
final class TicketsRequested extends TicketsEvent {
  const TicketsRequested({this.userId});
  final String? userId;
  @override
  List<Object?> get props => [userId];
}

final class TicketsReset extends TicketsEvent {
  const TicketsReset();
}

/// Recherche : transformer délibéré [debounce] — on n'invalide l'écran
/// qu'après une pause de frappe, pas à chaque caractère.
final class TicketsSearchChanged extends TicketsEvent {
  const TicketsSearchChanged(this.query);
  final String query;
  @override
  List<Object?> get props => [query];
}

final class TicketsState extends Equatable {
  const TicketsState({
    this.status = LoadStatus.initial,
    this.items = const [],
    this.failure,
    this.query = '',
    this.fromCache = false,
  });

  final LoadStatus status;
  final List<Ticket> items;
  final Failure? failure;

  /// Terme de recherche, piloté par le bloc (recherche debouncée).
  final String query;

  /// Vrai quand la liste affichée vient du cache et que le réseau a échoué.
  final bool fromCache;

  TicketsState copyWith({
    LoadStatus? status,
    List<Ticket>? items,
    Failure? failure,
    String? query,
    bool? fromCache,
  }) => TicketsState(
    status: status ?? this.status,
    items: items ?? this.items,
    failure: failure ?? this.failure,
    query: query ?? this.query,
    fromCache: fromCache ?? this.fromCache,
  );

  @override
  List<Object?> get props => [status, items, failure, query, fromCache];
}

EventTransformer<E> debounce<E>(Duration duration) =>
    (events, mapper) => events.debounce(duration).switchMap(mapper);

/// Une seule liste pour toute l'app. Chaque écran la filtre selon son besoin
/// (le serveur a déjà retiré ce que le rôle n'a pas le droit de voir).
class TicketsBloc extends Bloc<TicketsEvent, TicketsState> {
  TicketsBloc(
    this._getTickets, {
    GetCachedTickets? getCachedTickets,
    StartTicketsCacheSession? startCacheSession,
    CacheTickets? cacheTickets,
  }) : _getCached = getCachedTickets,
       _startCacheSession = startCacheSession,
       _cache = cacheTickets,
       super(const TicketsState()) {
    on<TicketsRequested>(_onRequested);
    on<TicketsReset>(_onReset);
    on<TicketsSearchChanged>(
      (e, emit) => emit(state.copyWith(query: e.query)),
      transformer: debounce<TicketsSearchChanged>(
        const Duration(milliseconds: 300),
      ),
    );
  }

  final GetTickets _getTickets;
  final GetCachedTickets? _getCached;
  final StartTicketsCacheSession? _startCacheSession;
  final CacheTickets? _cache;
  String? _activeUserId;
  int _generation = 0;

  Future<void> _onRequested(
    TicketsRequested e,
    Emitter<TicketsState> emit,
  ) async {
    if (e.userId != null && e.userId != _activeUserId) {
      _activeUserId = e.userId;
      _startCacheSession?.call(e.userId!);
      emit(const TicketsState());
    }
    final generation = ++_generation;
    final userId = _activeUserId;
    final hadItems = state.items.isNotEmpty;
    if (!hadItems) emit(const TicketsState(status: LoadStatus.loading));

    // 1. Le cache s'affiche immédiatement : l'app est utilisable hors ligne.
    final cached = userId == null
        ? const <Ticket>[]
        : (_getCached?.call(userId) ?? const <Ticket>[]);
    if (cached.isNotEmpty && !hadItems) {
      emit(
        TicketsState(
          status: LoadStatus.loaded,
          items: cached,
          query: state.query,
          fromCache: true,
        ),
      );
    }

    // 2. Le réseau remplace le cache dès qu'il répond.
    final result = await _getTickets();
    if (generation != _generation) return;
    switch (result) {
      case Ok(:final value):
        if (userId != null) await _cache?.call(userId, value);
        if (generation != _generation) return;
        emit(
          TicketsState(
            status: LoadStatus.loaded,
            items: value,
            query: state.query,
          ),
        );
      case Err(:final failure):
        // Si un cache est affiché, on le garde et on signale seulement l'échec.
        emit(
          TicketsState(
            status: LoadStatus.failure,
            items: state.items,
            failure: failure,
            query: state.query,
            fromCache: state.items.isNotEmpty,
          ),
        );
    }
  }

  Future<void> _onReset(TicketsReset e, Emitter<TicketsState> emit) async {
    _generation++;
    _activeUserId = null;
    emit(const TicketsState());
  }
}

/// Filtres communs aux listes.
List<Ticket> filterTickets(
  Iterable<Ticket> source, {
  TicketStatus? status,
  String? categoryId,
  String query = '',
}) {
  final q = query.trim().toLowerCase();
  return [
    for (final t in source)
      if ((status == null || t.status == status) &&
          (categoryId == null || t.categoryId == categoryId) &&
          (q.isEmpty ||
              '${t.title} ${t.placeName} ${t.room} ${t.code} ${t.categoryLabel}'
                  .toLowerCase()
                  .contains(q)))
        t,
  ];
}

/// Du plus récent au plus ancien.
List<Ticket> newestFirst(Iterable<Ticket> source) =>
    source.toList()..sort((a, b) => b.createdAt.compareTo(a.createdAt));
