import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/bloc/notice.dart';
import '../../../../core/error/failure.dart';
import '../../../../core/error/failure_text.dart';
import '../../../../core/result/result.dart';
import '../../../notifications/presentation/bloc/notifications_bloc.dart'
    show LoadStatus;
import '../../domain/entities/category.dart';
import '../../domain/usecases/categories_usecases.dart';

sealed class CategoriesEvent extends Equatable {
  const CategoriesEvent();
  @override
  List<Object?> get props => [];
}

final class CategoriesRequested extends CategoriesEvent {
  const CategoriesRequested();
}

final class CategorySaved extends CategoriesEvent {
  const CategorySaved({this.id, required this.name, required this.icon});

  /// null = nouvelle catégorie.
  final String? id;
  final String name;
  final String icon;
  @override
  List<Object?> get props => [id, name, icon];
}

final class CategoryDeleted extends CategoriesEvent {
  const CategoryDeleted(this.id);
  final String id;
  @override
  List<Object?> get props => [id];
}

final class CategoriesReset extends CategoriesEvent {
  const CategoriesReset();
}

final class CategoriesState extends Equatable {
  const CategoriesState({
    this.status = LoadStatus.initial,
    this.items = const [],
    this.failure,
    this.notice,
    this.savedSeq = 0,
  });

  final LoadStatus status;
  final List<Category> items;
  final Failure? failure;
  final Notice? notice;

  /// Augmente à chaque enregistrement réussi (la feuille se ferme).
  final int savedSeq;

  Category? byId(String id) {
    for (final c in items) {
      if (c.id == id) return c;
    }
    return null;
  }

  @override
  List<Object?> get props => [status, items, failure, notice, savedSeq];
}

class CategoriesBloc extends Bloc<CategoriesEvent, CategoriesState> {
  CategoriesBloc({
    required GetCategories getCategories,
    required CreateCategory createCategory,
    required UpdateCategory updateCategory,
    required DeleteCategory deleteCategory,
  }) : _get = getCategories,
       _create = createCategory,
       _update = updateCategory,
       _delete = deleteCategory,
       super(const CategoriesState()) {
    on<CategoriesRequested>(_onRequested);
    on<CategorySaved>(_onSaved);
    on<CategoryDeleted>(_onDeleted);
    on<CategoriesReset>((e, emit) => emit(const CategoriesState()));
  }

  final GetCategories _get;
  final CreateCategory _create;
  final UpdateCategory _update;
  final DeleteCategory _delete;
  final _notices = NoticeCounter();

  Future<void> _onRequested(
    CategoriesRequested e,
    Emitter<CategoriesState> emit,
  ) async {
    if (state.items.isEmpty) {
      emit(const CategoriesState(status: LoadStatus.loading));
    }
    switch (await _get()) {
      case Ok(:final value):
        emit(
          CategoriesState(
            status: LoadStatus.loaded,
            items: value,
            savedSeq: state.savedSeq,
          ),
        );
      case Err(:final failure):
        emit(
          CategoriesState(
            status: LoadStatus.failure,
            items: state.items,
            failure: failure,
            savedSeq: state.savedSeq,
          ),
        );
    }
  }

  CategoriesState _with({
    List<Category>? items,
    Notice? notice,
    int? savedSeq,
  }) => CategoriesState(
    status: LoadStatus.loaded,
    items: items ?? state.items,
    notice: notice,
    savedSeq: savedSeq ?? state.savedSeq,
  );

  Future<void> _onSaved(CategorySaved e, Emitter<CategoriesState> emit) async {
    final name = e.name.trim();
    if (name.isEmpty) {
      emit(_with(notice: _notices.make('Entrez le nom de la catégorie')));
      return;
    }
    final res = e.id == null
        ? await _create(name: name, icon: e.icon)
        : await _update(id: e.id!, name: name, icon: e.icon);
    switch (res) {
      case Ok():
        final list = await _get();
        emit(
          _with(
            items: list is Ok<List<Category>> ? list.value : null,
            notice: _notices.make(
              e.id == null ? 'Catégorie ajoutée' : 'Catégorie modifiée',
            ),
            savedSeq: state.savedSeq + 1,
          ),
        );
      case Err(:final failure):
        emit(_with(notice: _notices.make(failureText(failure))));
    }
  }

  Future<void> _onDeleted(
    CategoryDeleted e,
    Emitter<CategoriesState> emit,
  ) async {
    switch (await _delete(e.id)) {
      case Ok():
        emit(
          _with(
            items: [
              for (final c in state.items)
                if (c.id != e.id) c,
            ],
            notice: _notices.make('Catégorie supprimée'),
          ),
        );
      case Err(:final failure):
        emit(_with(notice: _notices.make(failureText(failure))));
    }
  }
}
