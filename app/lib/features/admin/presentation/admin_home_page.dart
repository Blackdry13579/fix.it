import '../../../core/widgets/fx_overlays.dart';
import '../../technicians/presentation/pages/technician_new_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../core/di/injection.dart';
import '../../../core/result/result.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/widgets/fixit_logo.dart';
import '../../../core/widgets/fx_button.dart';
import '../../../core/widgets/fx_field.dart';
import '../../../core/widgets/fx_layout.dart';
import '../../../core/widgets/fx_states.dart';
import '../../auth/domain/entities/app_user.dart';
import '../domain/admin_repository.dart';
import 'admin_cubit.dart';

class AdminHomePage extends StatelessWidget {
  const AdminHomePage({super.key});

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => AdminCubit(sl<AdminRepository>())..load(),
    child: const _AdminHomeView(),
  );
}

class _AdminHomeView extends StatelessWidget {
  const _AdminHomeView();

  Future<void> _createManager(BuildContext context) async {
    final cubit = context.read<AdminCubit>();
    final created = await showFxSheet<CreatedManager>(
      context,
      builder: (_) =>
          BlocProvider.value(value: cubit, child: const _CreateManagerDialog()),
    );
    if (created == null || !context.mounted) return;
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Responsable créé'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Transmets ce mot de passe provisoire à ${created.user.name} par un moyen sûr. Il ne sera plus affiché.',
            ),
            const SizedBox(height: 16),
            SelectableText(
              created.temporaryPassword,
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Terminé'),
          ),
        ],
      ),
    );
  }

  Future<void> _changeRole(
    BuildContext context,
    AppUser user,
    UserRole role,
  ) async {
    if (role == user.role) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Changer le rôle ?'),
        content: Text('${user.name} aura le rôle ${role.label.toLowerCase()}.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Annuler'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Confirmer'),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    final result = await context.read<AdminCubit>().updateRole(user, role);
    if (!context.mounted) return;
    final message = switch (result) {
      Ok<void>() => 'Rôle mis à jour.',
      Err<void>(:final failure) => failure.message,
    };
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) => SafeArea(
    bottom: false,
    child: BlocBuilder<AdminCubit, AdminState>(
      builder: (context, state) => PageColumn(
        max: 640,
        children: [
          const SizedBox(height: 12),
          const FixitLogo(size: 20),
          const SizedBox(height: 28),
          Text(
            'Administration',
            style: AppText.display(24, weight: FontWeight.w800),
          ),
          const SizedBox(height: 8),
          Text(
            'Gérez les comptes des responsables et des techniciens.',
            style: AppText.body(14, color: AppColors.grey, height: 1.45),
          ),
          const SizedBox(height: 24),
          FxButton(
            label: 'Créer un responsable',
            expand: true,
            onPressed: () => _createManager(context),
          ),
          const SizedBox(height: 10),
          FxButton(
            label: 'Créer un technicien',
            expand: true,
            style: FxButtonStyle.ghost,
            onPressed: () => showTechnicianCreationSheet(context),
          ),
          const SizedBox(height: 14),
          TextButton(
            onPressed: () => context.push('/technicians'),
            child: const Text('Voir les techniciens'),
          ),
          const SectionHeader('Comptes'),
          if (state.loading && state.users.isEmpty)
            const SkeletonCard()
          else if (state.error != null && state.users.isEmpty)
            ErrorState(onRetry: () => context.read<AdminCubit>().load())
          else if (state.users.isEmpty)
            const EmptyState(
              title: 'Aucun compte',
              text: 'Les comptes apparaîtront ici.',
              icon: 'users',
            )
          else
            for (final user in state.users)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Card(
                  color: Colors.white,
                  child: ListTile(
                    title: Text(
                      user.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    subtitle: Text(
                      '${user.email}\n${user.role.label}',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    isThreeLine: true,
                    trailing: PopupMenuButton<UserRole>(
                      tooltip: 'Modifier le rôle',
                      onSelected: (role) => _changeRole(context, user, role),
                      itemBuilder: (_) => [
                        for (final role in [
                          UserRole.reporter,
                          UserRole.technician,
                          UserRole.manager,
                        ])
                          PopupMenuItem(value: role, child: Text(role.label)),
                      ],
                    ),
                  ),
                ),
              ),
        ],
      ),
    ),
  );
}

class _CreateManagerDialog extends StatefulWidget {
  const _CreateManagerDialog();
  @override
  State<_CreateManagerDialog> createState() => _CreateManagerDialogState();
}

class _CreateManagerDialogState extends State<_CreateManagerDialog> {
  final _name = TextEditingController();
  final _email = TextEditingController();
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_name.text.trim().length < 3 ||
        !RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(_email.text.trim())) {
      setState(
        () => _error = 'Renseigne un nom et une adresse e-mail valides.',
      );
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    final result = await context.read<AdminCubit>().createManager(
      _name.text.trim(),
      _email.text.trim(),
    );
    if (!mounted) return;
    switch (result) {
      case Ok(value: final created):
        Navigator.pop(context, created);
      case Err(failure: final failure):
        setState(() {
          _busy = false;
          _error = failure.message;
        });
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !_busy,
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SheetTitle('Nouveau responsable'),
        const FieldLabel('Nom complet', compact: true),
        FxField(
          compact: true,
          hint: 'Nom complet',
          controller: _name,
          textInputAction: TextInputAction.next,
        ),
        const FieldLabel('Adresse e-mail', compact: true),
        FxField(
          compact: true,
          hint: 'adresse@exemple.com',
          controller: _email,
          keyboardType: TextInputType.emailAddress,
        ),
        if (_error != null)
          Padding(
            padding: const EdgeInsets.only(top: 10),
            child: Text(
              _error!,
              style: AppText.body(12, color: AppColors.error),
            ),
          ),
        const SizedBox(height: 22),
        Row(
          children: [
            Expanded(
              child: FxButton(
                label: 'Annuler',
                height: 44,
                expand: true,
                style: FxButtonStyle.ghost,
                onPressed: _busy ? null : () => Navigator.pop(context),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: FxButton(
                label: _busy ? 'Création…' : 'Créer',
                height: 44,
                expand: true,
                onPressed: _busy ? null : _submit,
              ),
            ),
          ],
        ),
      ],
    ),
  );
}
