import '../../../../core/result/result.dart';
import '../entities/app_user.dart';

abstract interface class AuthRepository {
  /// Si des jetons sont gardés sur l'appareil, renvoie la personne connectée, sinon null.
  Future<Result<AppUser?>> restoreSession();
  Future<Result<AppUser>> login({
    required String email,
    required String password,
  });

  /// Crée toujours un compte « demandeur » : le rôle n'est jamais choisi par l'app.
  Future<Result<AppUser>> register({
    required String name,
    required String email,
    required String password,
  });
  Future<Result<AppUser>> socialLogin({
    required String provider,
    required bool acceptedTerms,
  });
  Future<Result<AppUser>> updateProfile({
    required String name,
    required String email,
    String? currentPassword,
    String? newPassword,
  });
  Future<void> logout();
}
