import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/di/injection.dart';
import '../../../core/icons/management_icons.dart';
import '../../../core/responsive/responsive.dart';
import '../../../core/result/result.dart';
import '../../../core/shell/management_frame.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/widgets/fx_layout.dart';
import '../../../core/widgets/fx_states.dart';
import '../../auth/domain/entities/app_user.dart';
import '../../profile/presentation/cubit/settings_cubit.dart';
import '../../technicians/presentation/bloc/technicians_bloc.dart';
import '../domain/admin_repository.dart';
import 'admin_cubit.dart';

const _yellow = Color(0xFFF4D329);
const _ink = Color(0xFF171717);
const _line = Color(0xFFE9E9E9);

class AdminUsersPage extends StatelessWidget {
  const AdminUsersPage({super.key});
  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => AdminCubit(sl<AdminRepository>())..load(),
    child: const _UsersView(),
  );
}

class _UsersView extends StatefulWidget {
  const _UsersView();
  @override
  State<_UsersView> createState() => _UsersViewState();
}

class _UsersViewState extends State<_UsersView>
    with SingleTickerProviderStateMixin {
  final _scroll = ScrollController();
  final _filterLink = LayerLink();
  // Créé à la première ouverture du filtre : le créer dans dispose()
  // quand il n'a jamais servi lèverait une assertion.
  AnimationController? _filterAnimation;
  OverlayEntry? _filterEntry;
  UserRole? _role;
  String _query = '';
  String? _editing;

  @override
  void dispose() {
    _filterEntry?.remove();
    _filterAnimation?.dispose();
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _closeFilter() async {
    if (_filterEntry == null) return;
    await _filterAnimation?.reverse();
    _filterEntry?.remove();
    _filterEntry = null;
  }

  void _showFilter() {
    _filterAnimation ??= AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 380),
      reverseDuration: const Duration(milliseconds: 380),
    );
    if (_filterEntry != null) {
      _closeFilter();
      return;
    }
    final t = context.read<SettingsCubit>().state.t;
    _filterEntry = OverlayEntry(
      builder: (overlayContext) => Stack(
        children: [
          Positioned.fill(
            child: GestureDetector(
              behavior: HitTestBehavior.translucent,
              onTap: _closeFilter,
            ),
          ),
          Positioned(
            left: 0,
            top: 0,
            width: 185,
            child: CompositedTransformFollower(
              link: _filterLink,
              showWhenUnlinked: false,
              targetAnchor: Alignment.bottomRight,
              followerAnchor: Alignment.topRight,
              offset: const Offset(0, 5),
              child: Material(
                color: Colors.transparent,
                child: SizeTransition(
                  sizeFactor: CurvedAnimation(
                    parent: _filterAnimation!,
                    curve: Curves.easeInOutCubic,
                  ),
                  axisAlignment: -1,
                  child: FadeTransition(
                    opacity: _filterAnimation!,
                    child: Container(
                      width: 185,
                      padding: const EdgeInsets.all(7),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        boxShadow: const [
                          BoxShadow(
                            color: Color(0x22000000),
                            blurRadius: 12,
                            offset: Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          for (final option in <(UserRole?, String)>[
                            (null, 'Tous'),
                            (UserRole.manager, 'Responsables'),
                            (UserRole.technician, 'Techniciens'),
                            (UserRole.reporter, 'Demandeurs'),
                          ])
                            InkWell(
                              borderRadius: BorderRadius.circular(8),
                              onTap: () {
                                setState(() {
                                  _role = option.$1;
                                  _editing = null;
                                });
                                _closeFilter();
                              },
                              child: Container(
                                height: 37,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                ),
                                decoration: BoxDecoration(
                                  color: _role == option.$1
                                      ? const Color(0xFFFFF3CD)
                                      : Colors.transparent,
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        t(option.$2),
                                        style: AppText.body(13),
                                      ),
                                    ),
                                    if (_role == option.$1)
                                      const Icon(LucideIcons.check, size: 17),
                                  ],
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
    Overlay.of(context, rootOverlay: true).insert(_filterEntry!);
    _filterAnimation!.forward();
  }

  Future<void> _create() async {
    await _closeFilter();
    if (!mounted) return;
    final cubit = context.read<AdminCubit>();
    final technicians = context.read<TechniciansBloc>();
    final done = await showModalBottomSheet<bool>(
      constraints: BoxConstraints(
        maxWidth: context.isWide ? 640 : double.infinity,
      ),
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.white,
      barrierColor: Colors.black.withValues(alpha: .4),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      sheetAnimationStyle: const AnimationStyle(
        duration: Duration(milliseconds: 300),
        reverseDuration: Duration(milliseconds: 300),
        curve: Curves.easeOutCubic,
        reverseCurve: Curves.easeInCubic,
      ),
      builder: (ctx) =>
          BlocProvider.value(value: cubit, child: const _CreateUserSheet()),
    );
    if (done == true) technicians.add(const TechniciansRequested());
  }

  Future<void> _deactivate(AppUser user) async {
    final t = context.read<SettingsCubit>().state.t;
    final yes = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        title: Text(t('Désactiver le compte ?')),
        content: Text(
          '${user.name} : ${t('Le compte ne pourra plus se connecter. Les signalements seront conservés.')}',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(t('Annuler')),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(
              t('Désactiver'),
              style: const TextStyle(color: Color(0xFFDC2626)),
            ),
          ),
        ],
      ),
    );
    if (yes != true || !mounted) return;
    final result = await context.read<AdminCubit>().deactivate(user.id);
    if (!mounted) return;
    if (result case Err<void>(:final failure)) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(failure.message)));
    } else {
      context.read<TechniciansBloc>().add(const TechniciansRequested());
      setState(() => _editing = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = context.watch<SettingsCubit>().state.t;
    return Scaffold(
      backgroundColor: Colors.white,
      floatingActionButton: SizedBox(
        width: 52,
        height: 52,
        child: FloatingActionButton(
          onPressed: _create,
          backgroundColor: _yellow,
          elevation: 3,
          shape: const CircleBorder(),
          child: const Icon(LucideIcons.plus, color: _ink, size: 24),
        ),
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: context.isDesktop
                  ? 1200
                  : context.isWide
                  ? 1000
                  : 420,
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Column(
                children: [
                  ManagementTopBar(title: t('Utilisateurs'), yellowBack: true),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: Container(
                          height: 40,
                          decoration: BoxDecoration(
                            color: Colors.white,
                            border: Border.all(color: const Color(0xFFE5E5E5)),
                            borderRadius: BorderRadius.circular(24),
                            boxShadow: const [
                              BoxShadow(
                                color: Color(0x0A000000),
                                blurRadius: 7,
                                offset: Offset(0, 2),
                              ),
                            ],
                          ),
                          child: TextField(
                            onChanged: (v) => setState(() => _query = v),
                            style: AppText.body(13),
                            decoration: InputDecoration(
                              border: InputBorder.none,
                              isDense: true,
                              prefixIcon: const Icon(
                                LucideIcons.search,
                                color: Color(0xFF777777),
                                size: 19,
                              ),
                              hintText: t('Rechercher...'),
                              hintStyle: AppText.body(
                                13,
                                color: const Color(0xFF999999),
                              ),
                              contentPadding: const EdgeInsets.symmetric(
                                vertical: 10,
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 16),
                      CompositedTransformTarget(
                        link: _filterLink,
                        child: IconButton(
                          onPressed: _showFilter,
                          tooltip: t('Filtres'),
                          icon: const FixitFilterIcon(size: 25, color: _ink),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Expanded(
                    child: BlocBuilder<AdminCubit, AdminState>(
                      builder: (context, state) {
                        final q = _query.trim().toLowerCase();
                        final users = state.users
                            .where(
                              (u) =>
                                  (_role == null || u.role == _role) &&
                                  (u.name.toLowerCase().contains(q) ||
                                      u.email.toLowerCase().contains(q)),
                            )
                            .toList();
                        if (state.loading && state.users.isEmpty) {
                          return const SkeletonCard();
                        }
                        if (state.error != null && state.users.isEmpty) {
                          return ErrorState(
                            text: state.error!,
                            onRetry: () => context.read<AdminCubit>().load(),
                          );
                        }
                        return ListView(
                          controller: _scroll,
                          padding: const EdgeInsets.only(bottom: 82),
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    t(switch (_role) {
                                      UserRole.manager => 'Responsables',
                                      UserRole.technician => 'Techniciens',
                                      UserRole.reporter => 'Demandeurs',
                                      _ => 'Tous les utilisateurs',
                                    }),
                                    style: AppText.body(
                                      13,
                                      weight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                                Text(
                                  '${users.length} ${t(users.length > 1 ? 'comptes' : 'compte')}',
                                  style: AppText.body(
                                    12,
                                    color: const Color(0xFF777777),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            if (state.error != null)
                              Text(
                                state.error!,
                                style: AppText.body(12, color: Colors.red),
                              ),
                            if (users.isEmpty)
                              EmptyState(
                                title: t('Aucun compte trouvé'),
                                text: t(
                                  'Essayez une autre recherche ou un autre filtre.',
                                ),
                                icon: 'users',
                              )
                            else if (context.isDesktop) ...[
                              _UsersTableHeader(t: t),
                              const Divider(height: 1, color: _line),
                              for (final user in users) ...[
                                _UserCard(
                                  key: ValueKey(user.id),
                                  user: user,
                                  tableRow: true,
                                  expanded: _editing == user.id,
                                  onEdit: () => setState(
                                    () => _editing = _editing == user.id
                                        ? null
                                        : user.id,
                                  ),
                                  onCancel: () =>
                                      setState(() => _editing = null),
                                  onDelete: () => _deactivate(user),
                                ),
                                const Divider(height: 1, color: _line),
                              ],
                            ] else
                              SplitList(
                                columns: context.isWide ? 2 : 1,
                                spacing: 10,
                                itemCount: users.length,
                                itemBuilder: (i) {
                                  final user = users[i];
                                  return _UserCard(
                                    key: ValueKey(user.id),
                                    user: user,
                                    expanded: _editing == user.id,
                                    onEdit: () => setState(
                                      () => _editing = _editing == user.id
                                          ? null
                                          : user.id,
                                    ),
                                    onCancel: () =>
                                        setState(() => _editing = null),
                                    onDelete: () => _deactivate(user),
                                  );
                                },
                              ),
                          ],
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// En-tête du tableau des utilisateurs (ordinateur).
class _UsersTableHeader extends StatelessWidget {
  const _UsersTableHeader({required this.t});
  final String Function(String) t;

  @override
  Widget build(BuildContext context) {
    final style = AppText.body(
      11,
      weight: FontWeight.w700,
      color: const Color(0xFF777777),
    );
    return Padding(
      key: const ValueKey('admin-users-table-header'),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      child: Row(
        children: [
          const SizedBox(width: 46),
          Expanded(flex: 3, child: Text(t('Nom'), style: style)),
          Expanded(flex: 3, child: Text(t('E-mail'), style: style)),
          Expanded(flex: 2, child: Text(t('Rôle'), style: style)),
          SizedBox(
            width: 72,
            child: Text(t('Actions'), style: style, textAlign: TextAlign.right),
          ),
        ],
      ),
    );
  }
}

class _UserCard extends StatefulWidget {
  const _UserCard({
    super.key,
    required this.user,
    required this.expanded,
    required this.onEdit,
    required this.onCancel,
    required this.onDelete,
    this.tableRow = false,
  });
  final AppUser user;

  /// true sur ordinateur : la carte devient une ligne du tableau
  /// (Nom, E-mail, Rôle, Actions). L'édition dépliée reste identique.
  final bool tableRow;
  final bool expanded;
  final VoidCallback onEdit, onCancel, onDelete;
  @override
  State<_UserCard> createState() => _UserCardState();
}

class _UserCardState extends State<_UserCard> {
  late final _name = TextEditingController(text: widget.user.name);
  late final _email = TextEditingController(text: widget.user.email);
  final _password = TextEditingController();
  bool _busy = false;
  String? _error;
  @override
  void didUpdateWidget(covariant _UserCard old) {
    super.didUpdateWidget(old);
    if (widget.expanded && !old.expanded) {
      _name.text = widget.user.name;
      _email.text = widget.user.email;
      _password.clear();
      _error = null;
    }
  }

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final name = _name.text.trim(), email = _email.text.trim();
    if (name.length < 3 ||
        !RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(email) ||
        (_password.text.isNotEmpty && _password.text.length < 8)) {
      setState(
        () => _error =
            'Vérifiez le nom, l’e-mail et le mot de passe (8 caractères minimum).',
      );
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    final result = await context.read<AdminCubit>().edit(
      id: widget.user.id,
      name: name,
      email: email,
      newPassword: _password.text,
    );
    if (!mounted) return;
    setState(() => _busy = false);
    if (result case Err<void>(:final failure)) {
      setState(() => _error = failure.message);
    } else {
      context.read<TechniciansBloc>().add(const TechniciansRequested());
      widget.onCancel();
    }
  }

  Future<void> _showDetails() async {
    final user = widget.user;
    final open = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        title: Text(user.name),
        content: Text(
          '${user.role.label}\n${user.email}${user.specialties.isEmpty ? '' : '\n${user.specialties.join(', ')}'}',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Fermer'),
          ),
          if (user.isTechnician)
            TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Fiche technicien'),
            ),
        ],
      ),
    );
    if (open == true && mounted) context.push('/technicians/${user.id}');
  }

  @override
  Widget build(BuildContext context) {
    final user = widget.user, t = context.watch<SettingsCubit>().state.t;
    final words = user.name.trim().split(RegExp(r'\s+'));
    final initials = words
        .take(2)
        .map((w) => w.isEmpty ? '' : w.characters.first.toUpperCase())
        .join();
    final roleColor = switch (user.role) {
      UserRole.manager => const Color(0xFFB58A00),
      UserRole.technician => const Color(0xFFD97706),
      _ => const Color(0xFF777777),
    };
    final actions = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _SmallAction(
          icon: LucideIcons.pencil,
          tooltip: t('Modifier'),
          onTap: _busy ? null : widget.onEdit,
          color: widget.expanded ? const Color(0xFFB58A00) : _ink,
        ),
        _SmallAction(
          icon: LucideIcons.trash2,
          tooltip: t('Désactiver'),
          onTap: _busy ? null : widget.onDelete,
          color: const Color(0xFFDC2626),
        ),
      ],
    );
    final avatar = CircleAvatar(
      radius: 18,
      backgroundColor: const Color(0xFFFFF3CD),
      child: Text(initials, style: AppText.body(11, color: _ink)),
    );
    final header = widget.tableRow
        ? InkWell(
            onTap: _showDetails,
            child: Row(
              children: [
                avatar,
                const SizedBox(width: 10),
                Expanded(
                  flex: 3,
                  child: Text(
                    user.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.body(12.5, weight: FontWeight.w600),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  flex: 3,
                  child: Text(
                    user.email,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.body(11.5, color: const Color(0xFF777777)),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  flex: 2,
                  child: Text(
                    t(user.role.label),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.body(11, color: roleColor),
                  ),
                ),
                actions,
              ],
            ),
          )
        : InkWell(
            onTap: _showDetails,
            child: Row(
              children: [
                avatar,
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              user.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppText.body(
                                12.5,
                                weight: FontWeight.w600,
                              ),
                            ),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            t(user.role.label),
                            style: AppText.body(11, color: roleColor),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              user.email,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppText.body(
                                11.5,
                                color: const Color(0xFF777777),
                              ),
                            ),
                          ),
                          actions,
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
    return Container(
      margin: widget.tableRow
          ? EdgeInsets.zero
          : const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
      decoration: BoxDecoration(
        color: widget.expanded && widget.tableRow
            ? const Color(0xFFFFFBEB)
            : Colors.white,
        border: widget.tableRow
            ? null
            : Border.all(
                color: widget.expanded ? const Color(0xFFE1CC69) : _line,
              ),
        borderRadius: BorderRadius.circular(widget.tableRow ? 0 : 12),
      ),
      child: Column(
        children: [
          header,
          AnimatedSize(
            duration: const Duration(milliseconds: 420),
            curve: Curves.easeInOutCubic,
            alignment: Alignment.topCenter,
            child: widget.expanded
                ? Column(
                    children: [
                      const SizedBox(height: 10),
                      const Divider(height: 1, color: _line),
                      const SizedBox(height: 12),
                      _CompactInput(
                        controller: _name,
                        hint: t('Nom complet'),
                        icon: LucideIcons.userRound,
                      ),
                      const SizedBox(height: 8),
                      _CompactInput(
                        controller: _email,
                        hint: t('Adresse e-mail'),
                        icon: LucideIcons.mail,
                        email: true,
                      ),
                      const SizedBox(height: 8),
                      _CompactInput(
                        controller: _password,
                        hint: t('Nouveau mot de passe'),
                        icon: LucideIcons.lockKeyhole,
                        password: true,
                      ),
                      if (_error != null)
                        Padding(
                          padding: const EdgeInsets.only(top: 8),
                          child: Text(
                            _error!,
                            style: AppText.body(11, color: Colors.red),
                          ),
                        ),
                      const SizedBox(height: 10),
                      _FormButtons(
                        cancel: widget.onCancel,
                        submit: _save,
                        busy: _busy,
                        submitLabel: t('Enregistrer'),
                      ),
                    ],
                  )
                : const SizedBox(width: double.infinity),
          ),
        ],
      ),
    );
  }
}

class _SmallAction extends StatelessWidget {
  const _SmallAction({
    required this.icon,
    required this.tooltip,
    required this.onTap,
    required this.color,
  });
  final IconData icon;
  final String tooltip;
  final VoidCallback? onTap;
  final Color color;
  @override
  Widget build(BuildContext context) => SizedBox(
    width: 36,
    height: 36,
    child: IconButton(
      padding: EdgeInsets.zero,
      visualDensity: VisualDensity.compact,
      tooltip: tooltip,
      onPressed: onTap,
      icon: Icon(icon, size: 18, color: color),
    ),
  );
}

class _CompactInput extends StatefulWidget {
  const _CompactInput({
    required this.controller,
    required this.hint,
    required this.icon,
    this.password = false,
    this.email = false,
  });
  final TextEditingController controller;
  final String hint;
  final IconData icon;
  final bool password, email;
  @override
  State<_CompactInput> createState() => _CompactInputState();
}

class _CompactInputState extends State<_CompactInput> {
  bool _hidden = true;
  @override
  Widget build(BuildContext context) => SizedBox(
    height: 40,
    child: TextField(
      controller: widget.controller,
      obscureText: widget.password && _hidden,
      keyboardType: widget.email
          ? TextInputType.emailAddress
          : TextInputType.text,
      style: AppText.body(13),
      decoration: InputDecoration(
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(vertical: 9),
        hintText: widget.hint,
        hintStyle: AppText.body(13, color: const Color(0xFF9CA3AF)),
        prefixIcon: Icon(widget.icon, size: 18, color: const Color(0xFF777777)),
        prefixIconConstraints: const BoxConstraints(minWidth: 40),
        suffixIcon: widget.password
            ? IconButton(
                padding: EdgeInsets.zero,
                iconSize: 18,
                tooltip: 'Afficher ou masquer',
                onPressed: () => setState(() => _hidden = !_hidden),
                icon: Icon(
                  _hidden ? LucideIcons.eye : LucideIcons.eyeOff,
                  color: const Color(0xFF777777),
                ),
              )
            : null,
        suffixIconConstraints: const BoxConstraints(
          minWidth: 40,
          maxHeight: 40,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: Color(0xFFE5E5E5)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: _yellow, width: 1.4),
        ),
      ),
    ),
  );
}

class _FormButtons extends StatelessWidget {
  const _FormButtons({
    required this.cancel,
    required this.submit,
    required this.busy,
    required this.submitLabel,
  });
  final VoidCallback cancel, submit;
  final bool busy;
  final String submitLabel;
  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(
        child: SizedBox(
          height: 40,
          child: FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: _ink,
              foregroundColor: Colors.white,
              padding: EdgeInsets.zero,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            onPressed: busy ? null : cancel,
            child: Text(
              context.watch<SettingsCubit>().state.t('Annuler'),
              style: AppText.body(
                12,
                color: Colors.white,
                weight: FontWeight.w600,
              ),
            ),
          ),
        ),
      ),
      const SizedBox(width: 10),
      Expanded(
        child: SizedBox(
          height: 40,
          child: FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: _yellow,
              foregroundColor: _ink,
              padding: EdgeInsets.zero,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            onPressed: busy ? null : submit,
            child: Text(
              submitLabel,
              style: AppText.body(12, color: _ink, weight: FontWeight.w600),
            ),
          ),
        ),
      ),
    ],
  );
}

class _CreateUserSheet extends StatefulWidget {
  const _CreateUserSheet();
  @override
  State<_CreateUserSheet> createState() => _CreateUserSheetState();
}

class _CreateUserSheetState extends State<_CreateUserSheet> {
  final _name = TextEditingController(),
      _email = TextEditingController(),
      _password = TextEditingController();
  UserRole _role = UserRole.manager;
  bool _busy = false;
  String? _error;
  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_name.text.trim().length < 3 ||
        !RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(_email.text.trim()) ||
        _password.text.length < 8) {
      setState(
        () => _error =
            'Vérifiez le nom, l’e-mail et le mot de passe (8 caractères minimum).',
      );
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    final result = await context.read<AdminCubit>().provision(
      name: _name.text.trim(),
      email: _email.text.trim(),
      password: _password.text,
      role: _role,
    );
    if (!mounted) return;
    if (result case Err<void>(:final failure)) {
      setState(() {
        _busy = false;
        _error = failure.message;
      });
    } else {
      Navigator.pop(context, true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = context.watch<SettingsCubit>().state.t;
    return PopScope(
      canPop: !_busy,
      child: Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(18, 10, 18, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 34,
                  height: 4,
                  decoration: BoxDecoration(
                    color: const Color(0xFFCCCCCC),
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Text(
                t('Ajouter un utilisateur'),
                style: AppText.display(16, weight: FontWeight.w600),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  for (final role in [UserRole.manager, UserRole.technician])
                    Expanded(
                      child: InkWell(
                        onTap: () => setState(() => _role = role),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 17,
                              height: 17,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                border: Border.all(
                                  width: _role == role ? 5 : 1.4,
                                  color: _role == role
                                      ? _ink
                                      : const Color(0xFFAAAAAA),
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Flexible(
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                alignment: Alignment.centerLeft,
                                child: Text(
                                  t(role.label),
                                  style: AppText.body(13),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              _CompactInput(
                controller: _name,
                hint: t('Nom complet'),
                icon: LucideIcons.userRound,
              ),
              const SizedBox(height: 8),
              _CompactInput(
                controller: _email,
                hint: t('Adresse e-mail'),
                icon: LucideIcons.mail,
                email: true,
              ),
              const SizedBox(height: 8),
              _CompactInput(
                controller: _password,
                hint: t('Mot de passe'),
                icon: LucideIcons.lockKeyhole,
                password: true,
              ),
              if (_error != null)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(
                    _error!,
                    style: AppText.body(11, color: Colors.red),
                  ),
                ),
              const SizedBox(height: 12),
              _FormButtons(
                cancel: () => Navigator.pop(context),
                submit: _submit,
                busy: _busy,
                submitLabel: t('Créer'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
