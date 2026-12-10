import 'dart:convert';
import '../../../../core/error/failure.dart';
import '../../../../core/network/error_mapper.dart';
import '../../../../core/result/result.dart';
import '../../../../core/storage/token_storage.dart';
import '../../domain/entities/app_user.dart';
import '../../domain/repositories/auth_repository.dart';
import '../datasources/auth_remote_datasource.dart';
import '../datasources/social_identity_provider.dart';

class AuthRepositoryImpl implements AuthRepository {
  const AuthRepositoryImpl(this._remote, this._tokens, [this._social]);

  final AuthRemoteDataSource _remote;
  final TokenStorage _tokens;
  final SocialIdentityProvider? _social;

  Future<AppUser> _save(SessionDto s) async {
    // Ne jamais associer le profil précédent aux jetons du nouveau compte.
    await _tokens.clearCachedProfile();
    await _tokens.save(
      accessToken: s.accessToken,
      refreshToken: s.refreshToken,
    );
    await _saveProfile(s.user);
    return s.user;
  }

  Future<void> _saveProfile(AppUser user) => _tokens.saveCachedProfile(
    jsonEncode({
      'id': user.id,
      'name': user.name,
      'email': user.email,
      'role': user.role.api,
      'specialties': user.specialties,
      'since': user.since,
    }),
  );

  Future<AppUser?> _cachedProfile() async {
    final raw = await _tokens.readCachedProfile();
    if (raw == null) return null;
    try {
      final d = jsonDecode(raw) as Map<String, dynamic>;
      final role = UserRole.values.where((r) => r.api == d['role']).first;
      return AppUser(
        id: d['id'] as String,
        name: d['name'] as String,
        email: d['email'] as String,
        role: role,
        specialties: (d['specialties'] as List).cast<String>(),
        since: d['since'] as String,
      );
    } catch (_) {
      return null;
    }
  }

  @override
  Future<Result<AppUser?>> restoreSession() async {
    if (await _tokens.readAccessToken() == null) return const Ok(null);
    final res = await guard<AppUser?>(() => _remote.me());
    if (res case Ok(value: final user?)) {
      await _saveProfile(user);
      return res;
    }
    if (res case Err(failure: UnauthorizedFailure())) {
      await _tokens.clear();
      return const Ok(null);
    }
    if (res case Err(failure: NetworkFailure())) {
      final cached = await _cachedProfile();
      if (cached != null) return Ok(cached);
    }
    return res;
  }

  @override
  Future<Result<AppUser>> login({
    required String email,
    required String password,
  }) => guard(() async => _save(await _remote.login(email, password)));

  @override
  Future<Result<AppUser>> register({
    required String name,
    required String email,
    required String password,
  }) => guard(() async => _save(await _remote.register(name, email, password)));

  @override
  Future<Result<AppUser>> socialLogin({
    required String provider,
    required bool acceptedTerms,
  }) async {
    try {
      if (_social == null) {
        return const Err(ServerFailure('Connexion sociale indisponible.'));
      }
      final identity = await _social.signIn(provider);
      return guard(
        () async => _save(
          await _remote.socialLogin(
            provider: provider,
            idToken: identity.idToken,
            nonce: identity.nonce,
            acceptedTerms: acceptedTerms,
            name: identity.name,
          ),
        ),
      );
    } on SocialIdentityException catch (error) {
      return Err(ServerFailure(error.message));
    } catch (_) {
      return const Err(
        ServerFailure('Impossible de démarrer la connexion. Réessayez.'),
      );
    }
  }

  @override
  Future<Result<AppUser>> updateProfile({
    required String name,
    required String email,
    String? currentPassword,
    String? newPassword,
  }) => guard(() async {
    final user = await _remote.updateProfile(
      name,
      email,
      currentPassword: currentPassword,
      newPassword: newPassword,
    );
    await _saveProfile(user);
    return user;
  });

  @override
  Future<void> logout() async {
    final refresh = await _tokens.readRefreshToken();
    if (refresh != null) {
      try {
        await _remote.logout(refresh);
      } catch (_) {
        // Même si le serveur ne répond pas, on se déconnecte sur l'appareil.
      }
    }
    await _tokens.clear();
  }
}
