import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/di/injection.dart';
import '../../../../core/theme/app_text.dart';
import '../../../../core/icons/app_icon.dart';
import '../../../../core/utils/format.dart';
import '../../../../core/widgets/fx_button.dart';
import '../../../../core/widgets/fx_field.dart';
import '../../../../core/widgets/fx_layout.dart';
import '../../../../core/widgets/fx_overlays.dart';
import '../../../auth/domain/entities/app_user.dart';
import '../../../auth/presentation/bloc/auth_bloc.dart';
import '../../../notifications/presentation/widgets/notification_bell.dart';
import '../../../tickets/presentation/widgets/manager_menu_button.dart';
import '../cubit/settings_cubit.dart';
import '../cubit/notification_preference_cubit.dart';

/// Onglet « Profil » des trois rôles.
class ProfilePage extends StatelessWidget {
  const ProfilePage({super.key});

  Future<void> _logout(BuildContext context) async {
    final t = context.read<SettingsCubit>().state.t;
    final ok = await showFxDialog<bool>(
      context,
      icon: 'logout',
      title: t('Se déconnecter ?'),
      text: t('Voulez-vous vraiment vous déconnecter ?'),
      actions: (dialogContext) => [
        OutlinedButton(
          onPressed: () => Navigator.pop(dialogContext, false),
          child: FittedBox(child: Text(t('Annuler'))),
        ),
        FilledButton(
          style: FilledButton.styleFrom(
            backgroundColor: AppColors.ink,
            foregroundColor: Colors.white,
          ),
          onPressed: () => Navigator.pop(dialogContext, true),
          child: FittedBox(child: Text(t('Se déconnecter'))),
        ),
      ],
    );
    if (ok == true && context.mounted) {
      context.read<AuthBloc>().add(const AuthLogoutRequested());
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthBloc>().state;
    if (auth is! AuthLoggedIn) return const SizedBox.shrink();
    final user = auth.user;
    final settings = context.watch<SettingsCubit>().state;
    return SafeArea(
      bottom: false,
      child: PageColumn(
        max: 640,
        children: [
          const SizedBox(height: 10),
          TitleHeader(
            settings.t('Profil'),
            titleColor: (user.canManageTickets || user.isTechnician)
                ? const Color(0xFF666666)
                : null,
            titleSize: (user.canManageTickets || user.isTechnician) ? 17 : 22,
            titleWeight: (user.canManageTickets || user.isTechnician)
                ? FontWeight.w700
                : FontWeight.w800,
            titleLetterSpacing: (user.canManageTickets || user.isTechnician)
                ? 0
                : -0.4,
            actions: [
              const NotificationBell(),
              if (user.canManageTickets) const MenuButton(),
            ],
          ),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 14),
            child: Column(
              children: [
                Container(
                  width: 76,
                  height: 76,
                  alignment: Alignment.center,
                  decoration: const BoxDecoration(
                    color: Color(0xFFFFF3CC),
                    shape: BoxShape.circle,
                  ),
                  child: Text(
                    initialsOf(user.name).toUpperCase(),
                    style: AppText.body(23, weight: FontWeight.w700),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  user.name,
                  textAlign: TextAlign.center,
                  style: AppText.display(20, weight: FontWeight.w800),
                ),
                const SizedBox(height: 2),
                Text(
                  user.email,
                  style: AppText.body(13.5, color: AppColors.ink2),
                ),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFF3CC),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    user.role.label,
                    style: AppText.body(12, weight: FontWeight.w600),
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(
              settings.t('MON COMPTE'),
              style: AppText.body(
                11,
                color: AppColors.mute,
                weight: FontWeight.w700,
              ),
            ),
          ),
          MenuGroup(
            radius: (user.isReporter || user.isTechnician) ? 16 : 20,
            children: [
              if (!user.isTechnician)
                MenuRow(
                  icon: 'edit',
                  compact: user.canManageTickets || user.isTechnician,
                  label: settings.t('Modifier mes informations'),
                  onTap: () => _showEditSheet(context, user),
                ),
              _NotificationPreferenceRow(
                key: ValueKey(user.id),
                compact: user.canManageTickets || user.isTechnician,
              ),
              MenuRow(
                icon: 'globe',
                compact: user.canManageTickets || user.isTechnician,
                label: settings.t('Changer de langue'),
                trailing: Text(
                  settings.language == 'fr' ? 'Français  ›' : 'English  ›',
                  style: AppText.body(12, color: AppColors.mute),
                ),
                onTap: () => _showLanguage(context),
              ),
              MenuRow(
                icon: 'shield',
                compact: user.canManageTickets || user.isTechnician,
                label: settings.t('Politique de confidentialité'),
                onTap: () => Navigator.of(context, rootNavigator: true).push(
                  MaterialPageRoute<void>(builder: (_) => const _PrivacyPage()),
                ),
              ),
              if (user.isTechnician)
                MenuRow(
                  icon: 'check',
                  compact: true,
                  label: settings.t('Mes interventions'),
                  onTap: () => context.go('/my-reports'),
                ),
            ],
          ),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              onPressed: () => _logout(context),
              icon: const AppIcon('logout', color: Color(0xFFC43B35), size: 18),
              label: Text(
                settings.t('Se déconnecter'),
                style: AppText.body(14, color: const Color(0xFFC43B35)),
              ),
            ),
          ),
          const SizedBox(height: 4),
          Center(
            child: Text(
              'FixIt · Version 1.0',
              style: AppText.body(12.5, color: AppColors.mute),
            ),
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }
}

class _NotificationPreferenceRow extends StatelessWidget {
  const _NotificationPreferenceRow({super.key, this.compact = false});
  final bool compact;

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => NotificationPreferenceCubit(sl())..load(),
    child:
        BlocConsumer<NotificationPreferenceCubit, NotificationPreferenceState>(
          listenWhen: (previous, current) =>
              current.error != null && previous.error != current.error,
          listener: (context, state) => ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text(state.error!))),
          builder: (context, state) => MenuRow(
            icon: 'bell',
            compact: compact,
            label: state.enabled == null && !state.busy
                ? 'Notifications · Réessayer'
                : 'Notifications',
            onTap: state.busy
                ? null
                : () {
                    final cubit = context.read<NotificationPreferenceCubit>();
                    if (state.enabled == null) {
                      cubit.load();
                    } else {
                      cubit.toggle();
                    }
                  },
            trailing: state.busy
                ? const SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : FxSwitch(on: state.enabled ?? false),
          ),
        ),
  );
}

Future<void> _showEditSheet(BuildContext context, AppUser user) {
  final bloc = context.read<AuthBloc>();
  return showFxSheet<void>(
    context,
    builder: (_) => BlocProvider.value(
      value: bloc,
      child: _EditSheet(user: user),
    ),
  );
}

class _EditSheet extends StatefulWidget {
  const _EditSheet({required this.user});

  final AppUser user;

  @override
  State<_EditSheet> createState() => _EditSheetState();
}

class _EditSheetState extends State<_EditSheet> {
  late final _name = TextEditingController(text: widget.user.name);
  late final _email = TextEditingController(text: widget.user.email);
  final _password = TextEditingController();
  String? _nameError, _emailError, _passwordError;

  Future<void> _save() async {
    setState(() {
      _nameError = _name.text.trim().length < 3
          ? 'Entrez votre nom complet.'
          : null;
      _emailError =
          !RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(_email.text.trim())
          ? 'Entrez une adresse e-mail valide.'
          : null;
      _passwordError = _password.text.isNotEmpty && _password.text.length < 8
          ? '8 caractères au minimum.'
          : null;
    });
    if (_nameError != null || _emailError != null || _passwordError != null) {
      return;
    }
    String? currentPassword;
    if (_password.text.isNotEmpty) {
      currentPassword = await showDialog<String>(
        context: context,
        useRootNavigator: true,
        builder: (_) => const _ReauthenticateDialog(),
      );
      if (!mounted || currentPassword == null || currentPassword.isEmpty) {
        return;
      }
    }
    if (!mounted) return;
    context.read<AuthBloc>().add(
      AuthProfileUpdated(
        name: _name.text,
        email: _email.text,
        currentPassword: currentPassword,
        newPassword: _password.text.isEmpty ? null : _password.text,
      ),
    );
  }

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = context.watch<SettingsCubit>().state.t;
    return BlocListener<AuthBloc, AuthState>(
      listenWhen: (a, b) =>
          a is AuthLoggedIn &&
          b is AuthLoggedIn &&
          b.profileVersion > a.profileVersion,
      listener: (context, _) => Navigator.of(context).pop(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          SheetTitle(t('Modifier mes informations')),
          FieldLabel(t('Nom complet')),
          FxField(
            hint: t('Nom complet'),
            controller: _name,
            errorText: _nameError,
            textInputAction: TextInputAction.next,
          ),
          FieldLabel(t('Adresse e-mail')),
          FxField(
            hint: 'prenom.nom@campus.bf',
            controller: _email,
            errorText: _emailError,
            keyboardType: TextInputType.emailAddress,
          ),
          FieldLabel(t('Nouveau mot de passe')),
          FxField(
            hint: t('Nouveau mot de passe'),
            controller: _password,
            obscure: true,
            errorText: _passwordError,
          ),
          const SizedBox(height: 5),
          Text(
            t('Laisser vide pour conserver le mot de passe actuel.'),
            style: AppText.body(12, color: AppColors.mute),
          ),
          if ((context.watch<AuthBloc>().state as AuthLoggedIn)
                  .profileErrors['currentPassword']
              case final String error)
            Text(error, style: AppText.body(12, color: AppColors.error)),
          const SizedBox(height: 18),
          FxButton(label: t('Enregistrer'), expand: true, onPressed: _save),
        ],
      ),
    );
  }
}

class _ReauthenticateDialog extends StatefulWidget {
  const _ReauthenticateDialog();
  @override
  State<_ReauthenticateDialog> createState() => _ReauthenticateDialogState();
}

class _ReauthenticateDialogState extends State<_ReauthenticateDialog> {
  final controller = TextEditingController();
  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Confirmer votre identité'),
    content: FxField(
      hint: 'Mot de passe actuel',
      controller: controller,
      obscure: true,
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Annuler'),
      ),
      TextButton(
        onPressed: () => Navigator.pop(context, controller.text),
        child: const Text('Confirmer'),
      ),
    ],
  );
}

Future<void> _showLanguage(BuildContext context) async {
  final cubit = context.read<SettingsCubit>();
  await showDialog<void>(
    context: context,
    useRootNavigator: true,
    builder: (context) => Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(17)),
      child: SizedBox(
        width: 240,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                cubit.state.t('Changer de langue'),
                style: AppText.display(14),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  for (final language in ['fr', 'en'])
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 3),
                        child: InkWell(
                          onTap: () async {
                            await cubit.setLanguage(language);
                            if (context.mounted) Navigator.pop(context);
                          },
                          child: Container(
                            padding: const EdgeInsets.symmetric(vertical: 8),
                            decoration: BoxDecoration(
                              color: cubit.state.language == language
                                  ? const Color(0xFFFFF3CC)
                                  : const Color(0xFFF5F5F5),
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(
                                color: cubit.state.language == language
                                    ? AppColors.brand
                                    : Colors.transparent,
                              ),
                            ),
                            child: Column(
                              children: [
                                Text(
                                  language == 'fr' ? 'Français' : 'English',
                                  style: AppText.body(12),
                                ),
                                const SizedBox(height: 5),
                                SvgPicture.string(
                                  language == 'fr' ? _frFlag : _ukFlag,
                                  width: 26,
                                  height: 16,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

const _frFlag =
    '''<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 3 2"><path fill="#002395" d="M0 0h1v2H0z"/><path fill="#fff" d="M1 0h1v2H1z"/><path fill="#ed2939" d="M2 0h1v2H2z"/></svg>''';
const _ukFlag =
    '''<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 60 30"><clipPath id="c"><path d="M0 0v30h60V0z"/></clipPath><g clip-path="url(#c)"><path fill="#012169" d="M0 0h60v30H0z"/><path d="M0 0l60 30M60 0L0 30" stroke="#fff" stroke-width="6"/><path d="M0 0l60 30M60 0L0 30" stroke="#c8102e" stroke-width="2"/><path d="M30 0v30M0 15h60" stroke="#fff" stroke-width="10"/><path d="M30 0v30M0 15h60" stroke="#c8102e" stroke-width="6"/></g></svg>''';

class _PrivacyPage extends StatelessWidget {
  const _PrivacyPage();
  @override
  Widget build(BuildContext context) {
    final en = context.watch<SettingsCubit>().state.language == 'en';
    return Scaffold(
      appBar: AppBar(
        title: Text(en ? 'Privacy policy' : 'Politique de confidentialité'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          Text(
            en
                ? 'Information processed by FixIt'
                : 'Informations traitées par FixIt',
            style: AppText.display(18),
          ),
          const SizedBox(height: 16),
          Text(
            en
                ? 'FixIt uses your name and email address to manage your account. Reports may include a description, photographs and a location that you provide or choose to obtain from your device. These details are used to handle and follow up maintenance requests. Public reports can be seen by other users.\n\nYour account credentials are stored as a password hash. Information is sent to the FixIt server; report photos may be stored by the configured image hosting provider.\n\nFor questions about retention, access, correction or deletion, contact the administrator of your FixIt installation. The applicable retention periods and contact details must be supplied by that administrator.'
                : 'FixIt utilise votre nom et votre adresse e-mail pour gérer votre compte. Les signalements peuvent contenir une description, des photos et une position que vous indiquez ou choisissez d’obtenir depuis votre appareil. Ces informations servent à traiter et à suivre les demandes de maintenance. Les signalements publics peuvent être consultés par les autres utilisateurs.\n\nLes mots de passe sont stockés sous forme de hash. Les informations sont transmises au serveur FixIt ; les photos peuvent être stockées chez le fournisseur d’hébergement d’images configuré.\n\nPour toute question sur la conservation, l’accès, la correction ou la suppression de vos données, contactez l’administrateur de votre installation FixIt. Les durées de conservation et les coordonnées doivent être précisées par cet administrateur.',
            style: AppText.body(14, height: 1.6),
          ),
        ],
      ),
    );
  }
}
