import 'package:equatable/equatable.dart';

/// Tout ce qui peut mal tourner, dans le langage de l'app
/// (pas dans celui de Dio, de HTTP ou de MongoDB).
sealed class Failure extends Equatable {
  const Failure(this.message);

  final String message;

  @override
  List<Object?> get props => [message];
}

/// Pas de connexion, délai dépassé...
final class NetworkFailure extends Failure {
  const NetworkFailure([
    super.message =
        'Impossible de joindre le serveur. Vérifiez votre connexion.',
  ]);
}

/// 401 : identifiants absents, invalides ou expirés.
final class UnauthorizedFailure extends Failure {
  const UnauthorizedFailure([super.message = 'Veuillez vous reconnecter.']);
}

/// 403 : la personne n'a pas le droit de faire cette action.
final class ForbiddenFailure extends Failure {
  const ForbiddenFailure([
    super.message = 'Vous n’avez pas le droit de faire cela.',
  ]);
}

/// 404 : la ressource n'existe pas (ou plus).
final class NotFoundFailure extends Failure {
  const NotFoundFailure([super.message = 'Élément introuvable.']);
}

/// 409 : la règle métier refuse l'action (ex. technicien occupé).
final class ConflictFailure extends Failure {
  const ConflictFailure(super.message);
}

/// 422 : le serveur refuse les données envoyées.
final class ValidationFailure extends Failure {
  const ValidationFailure(super.message, {this.fieldErrors = const {}});

  /// Nom du champ -> premier message d'erreur de ce champ.
  final Map<String, String> fieldErrors;

  @override
  List<Object?> get props => [message, fieldErrors];
}

/// Toute autre erreur de l'API (500...) ou un bug.
final class ServerFailure extends Failure {
  const ServerFailure([super.message = 'Un problème est survenu. Réessayez.']);
}
