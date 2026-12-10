import '../../../../core/result/result.dart';
import '../entities/app_user.dart';
import '../repositories/auth_repository.dart';

class RestoreSession {
  const RestoreSession(this._repo);
  final AuthRepository _repo;
  Future<Result<AppUser?>> call() => _repo.restoreSession();
}

class Login {
  const Login(this._repo);
  final AuthRepository _repo;
  Future<Result<AppUser>> call({
    required String email,
    required String password,
  }) => _repo.login(email: email, password: password);
}

class Register {
  const Register(this._repo);
  final AuthRepository _repo;
  Future<Result<AppUser>> call({
    required String name,
    required String email,
    required String password,
  }) => _repo.register(name: name, email: email, password: password);
}

class SocialLogin {
  const SocialLogin(this._repo);
  final AuthRepository _repo;
  Future<Result<AppUser>> call({
    required String provider,
    required bool acceptedTerms,
  }) => _repo.socialLogin(provider: provider, acceptedTerms: acceptedTerms);
}

class UpdateProfile {
  const UpdateProfile(this._repo);
  final AuthRepository _repo;
  Future<Result<AppUser>> call({
    required String name,
    required String email,
    String? currentPassword,
    String? newPassword,
  }) => newPassword == null
      ? _repo.updateProfile(name: name, email: email)
      : _repo.updateProfile(
          name: name,
          email: email,
          currentPassword: currentPassword,
          newPassword: newPassword,
        );
}

class Logout {
  const Logout(this._repo);
  final AuthRepository _repo;
  Future<void> call() => _repo.logout();
}
