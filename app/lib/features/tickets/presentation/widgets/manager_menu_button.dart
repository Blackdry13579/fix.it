import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/shell/app_shell.dart';
import '../../../auth/presentation/bloc/auth_bloc.dart';
import '../../../../core/icons/management_icons.dart';

/// Bouton « menu » (3 traits) qui ouvre le tiroir du responsable, à côté de la cloche.
class MenuButton extends StatelessWidget {
  const MenuButton({super.key});

  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: 'Menu',
    icon: const FixitMenuIcon(size: 24),
    onPressed: () {
      final auth = context.read<AuthBloc>().state;
      if (auth is AuthLoggedIn) showManagementDrawer(context, auth.user);
    },
  );
}
