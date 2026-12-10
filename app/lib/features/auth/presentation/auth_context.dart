import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../domain/entities/app_user.dart';
import 'bloc/auth_bloc.dart';

extension AuthContext on BuildContext {
  /// La personne connectée, ou null pendant la déconnexion.
  AppUser? get maybeUser {
    final s = read<AuthBloc>().state;
    return s is AuthLoggedIn ? s.user : null;
  }
}
