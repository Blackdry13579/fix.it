import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Écrit dans la console les erreurs des blocs (seulement en mode développement).
class AppBlocObserver extends BlocObserver {
  const AppBlocObserver();

  @override
  void onError(BlocBase<dynamic> bloc, Object error, StackTrace stackTrace) {
    if (kDebugMode) debugPrint('[Bloc] ${bloc.runtimeType} : $error');
    super.onError(bloc, error, stackTrace);
  }

  @override
  void onTransition(
    Bloc<dynamic, dynamic> bloc,
    Transition<dynamic, dynamic> transition,
  ) {
    if (kDebugMode) {
      debugPrint(
        '[Bloc] ${bloc.runtimeType} : ${transition.event.runtimeType}',
      );
    }
    super.onTransition(bloc, transition);
  }
}
