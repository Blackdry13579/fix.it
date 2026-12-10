import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Contrat : le reste de l'app ne sait pas OÙ les jetons sont gardés.
abstract interface class TokenStorage {
  Future<String?> readAccessToken();
  Future<String?> readRefreshToken();
  Future<String?> readCachedProfile();
  Future<void> saveCachedProfile(String profile);
  Future<void> clearCachedProfile();
  Future<void> save({
    required String accessToken,
    required String refreshToken,
  });
  Future<void> clear();
}

/// Garde les jetons dans le Keychain (iOS) / Keystore (Android) / stockage chiffré (web).
/// Jamais dans SharedPreferences : c'est un fichier en clair.
class SecureTokenStorage implements TokenStorage {
  SecureTokenStorage(this._storage);

  final FlutterSecureStorage _storage;

  static const _accessKey = 'access_token';
  static const _refreshKey = 'refresh_token';
  static const _profileKey = 'cached_session_profile';

  @override
  Future<String?> readAccessToken() => _storage.read(key: _accessKey);

  @override
  Future<String?> readRefreshToken() => _storage.read(key: _refreshKey);

  @override
  Future<String?> readCachedProfile() => _storage.read(key: _profileKey);
  @override
  Future<void> saveCachedProfile(String profile) =>
      _storage.write(key: _profileKey, value: profile);
  @override
  Future<void> clearCachedProfile() => _storage.delete(key: _profileKey);

  @override
  Future<void> save({
    required String accessToken,
    required String refreshToken,
  }) async {
    await _storage.write(key: _accessKey, value: accessToken);
    await _storage.write(key: _refreshKey, value: refreshToken);
  }

  @override
  Future<void> clear() async {
    await _storage.delete(key: _accessKey);
    await _storage.delete(key: _refreshKey);
    await clearCachedProfile();
  }
}

/// Version en mémoire : utilisée par les tests et par le mode démonstration.
class MemoryTokenStorage implements TokenStorage {
  String? _access;
  String? _refresh;
  String? _profile;

  @override
  Future<String?> readAccessToken() async => _access;

  @override
  Future<String?> readRefreshToken() async => _refresh;

  @override
  Future<String?> readCachedProfile() async => _profile;
  @override
  Future<void> saveCachedProfile(String profile) async => _profile = profile;
  @override
  Future<void> clearCachedProfile() async => _profile = null;

  @override
  Future<void> save({
    required String accessToken,
    required String refreshToken,
  }) async {
    _access = accessToken;
    _refresh = refreshToken;
  }

  @override
  Future<void> clear() async {
    _access = null;
    _refresh = null;
    _profile = null;
  }
}
