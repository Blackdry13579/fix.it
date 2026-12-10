import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'app.dart';
import 'core/bloc/app_bloc_observer.dart';
import 'core/config/app_config.dart';
import 'core/di/injection.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (!AppConfig.useMock && !AppConfig.hasValidApiUrl) {
    runApp(const _MissingApiConfiguration());
    return;
  }
  Bloc.observer = const AppBlocObserver();
  await configureDependencies();
  runApp(const FixItApp());
}

class _MissingApiConfiguration extends StatelessWidget {
  const _MissingApiConfiguration();

  @override
  Widget build(BuildContext context) => const MaterialApp(
    home: Scaffold(
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: EdgeInsets.all(24),
            child: Text(
              'FixIt ne peut pas se connecter : l’adresse du serveur n’a pas encore été configurée.',
              textAlign: TextAlign.center,
            ),
          ),
        ),
      ),
    ),
  );
}
