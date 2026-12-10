import 'package:flutter/widgets.dart';

/// Clé du Navigator principal : sert à afficher un toast depuis n'importe où (ex. après la connexion).
final GlobalKey<NavigatorState> rootNavigatorKey = GlobalKey<NavigatorState>(
  debugLabel: 'root',
);
