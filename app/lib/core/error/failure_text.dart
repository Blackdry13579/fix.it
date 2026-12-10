import 'failure.dart';

/// Le texte le plus utile à montrer à la personne pour une [Failure].
/// Pour une erreur de formulaire (422) : le premier message de champ.
String failureText(Failure failure) {
  if (failure is ValidationFailure && failure.fieldErrors.isNotEmpty) {
    return failure.fieldErrors.values.first;
  }
  return failure.message;
}
