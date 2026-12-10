import '../error/failure.dart';

/// Résultat d'une opération qui peut échouer : soit une valeur, soit une Failure.
///
/// Les repositories renvoient un Result au lieu de lancer une exception :
/// le compilateur oblige l'appelant à traiter le cas d'erreur.
sealed class Result<T> {
  const Result();
}

final class Ok<T> extends Result<T> {
  const Ok(this.value);

  final T value;
}

final class Err<T> extends Result<T> {
  const Err(this.failure);

  final Failure failure;
}
