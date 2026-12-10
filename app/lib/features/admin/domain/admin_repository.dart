import '../../../core/result/result.dart';
import '../../auth/domain/entities/app_user.dart';

class CreatedManager {
  const CreatedManager({required this.user, required this.temporaryPassword});
  final AppUser user;
  final String temporaryPassword;
}

abstract interface class AdminRepository {
  Future<Result<List<AppUser>>> listUsers();
  Future<Result<void>> provision({
    required String name,
    required String email,
    required String password,
    required UserRole role,
  });
  Future<Result<void>> edit({
    required String id,
    required String name,
    required String email,
    String? newPassword,
  });
  Future<Result<void>> deactivate(String id);
  Future<Result<CreatedManager>> createManager({
    required String name,
    required String email,
  });
  Future<Result<void>> updateRole({
    required String userId,
    required UserRole role,
  });
}
