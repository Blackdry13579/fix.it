/// Configuration fixée à la compilation.
///
/// Lancer avec la vraie API :
///   flutter run --dart-define=USE_MOCK=false --dart-define=API_BASE_URL=http://localhost:3000/api/v1
abstract final class AppConfig {
  /// Fournie à la compilation pour le mode connecté ; aucune adresse réelle par défaut.
  static const apiBaseUrl = String.fromEnvironment('API_BASE_URL');

  /// Identifiants publics OAuth ; aucune clé privée ne doit être embarquée.
  static const googleServerClientId = String.fromEnvironment(
    'GOOGLE_SERVER_CLIENT_ID',
  );
  static const googleIosClientId = String.fromEnvironment(
    'GOOGLE_IOS_CLIENT_ID',
  );
  static const appleServiceId = String.fromEnvironment('APPLE_SERVICE_ID');
  static const appleRedirectUrl = String.fromEnvironment('APPLE_REDIRECT_URL');

  /// true = faux serveur intégré à l'app (données de démonstration, aucun backend nécessaire).
  /// false = vraie API.
  static const useMock = bool.fromEnvironment('USE_MOCK', defaultValue: false);

  static bool get hasValidApiUrl {
    final uri = Uri.tryParse(apiBaseUrl);
    return uri != null &&
        (uri.scheme == 'http' || uri.scheme == 'https') &&
        uri.host.isNotEmpty;
  }

  /// Nombre maximum d'interventions actives (Affecté + En cours) par technicien.
  static const maxActiveTickets = 3;
}
