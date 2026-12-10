import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/result/result.dart';
import '../../auth/domain/entities/app_user.dart';
import '../domain/admin_repository.dart';

class AdminState {
  const AdminState({this.users = const [], this.loading = false, this.error});
  final List<AppUser> users;
  final bool loading;
  final String? error;
}

class AdminCubit extends Cubit<AdminState> {
  AdminCubit(this._repository) : super(const AdminState());
  final AdminRepository _repository;

  Future<void> load() async {
    emit(AdminState(users: state.users, loading: true));
    final result = await _repository.listUsers();
    if (isClosed) return;
    switch (result) {
      case Ok(value: final users):
        emit(AdminState(users: users));
      case Err(failure: final failure):
        emit(AdminState(users: state.users, error: failure.message));
    }
  }

  Future<Result<CreatedManager>> createManager(
    String name,
    String email,
  ) async {
    final result = await _repository.createManager(name: name, email: email);
    if (result is Ok<CreatedManager> && !isClosed) await load();
    return result;
  }

  Future<Result<void>> provision({
    required String name,
    required String email,
    required String password,
    required UserRole role,
  }) async {
    final result = await _repository.provision(
      name: name,
      email: email,
      password: password,
      role: role,
    );
    if (result is Ok<void> && !isClosed) await load();
    return result;
  }

  Future<Result<void>> edit({
    required String id,
    required String name,
    required String email,
    String? newPassword,
  }) async {
    final result = await _repository.edit(
      id: id,
      name: name,
      email: email,
      newPassword: newPassword,
    );
    if (result is Ok<void> && !isClosed) await load();
    return result;
  }

  Future<Result<void>> deactivate(String id) async {
    final result = await _repository.deactivate(id);
    if (result is Ok<void> && !isClosed) await load();
    return result;
  }

  Future<Result<void>> updateRole(AppUser user, UserRole role) async {
    final result = await _repository.updateRole(userId: user.id, role: role);
    if (result is Ok<void> && !isClosed) await load();
    return result;
  }
}
