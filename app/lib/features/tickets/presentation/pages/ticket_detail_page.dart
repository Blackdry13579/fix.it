import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/icons/app_icon.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text.dart';
import '../../../../core/utils/format.dart';
import '../../../../core/widgets/category_art.dart';
import '../../../../core/widgets/fx_avatar.dart';
import '../../../../core/widgets/fx_button.dart';
import '../../../../core/widgets/fx_chip.dart';
import '../../../../core/widgets/fx_layout.dart';
import '../../../../core/widgets/fx_overlays.dart';
import '../../../../core/widgets/fx_states.dart';
import '../../../auth/domain/entities/app_user.dart';
import '../../../auth/presentation/auth_context.dart';
import '../../../technicians/presentation/bloc/technicians_bloc.dart';
import '../../domain/entities/ticket.dart';
import '../bloc/ticket_detail_bloc.dart';
import '../refresh.dart';
import '../widgets/chat.dart';
import '../widgets/status_pill.dart';
import '../widgets/ticket_sheets.dart';

/// Détail d'une panne. Ce qui s'affiche dépend du rôle :
/// le demandeur ne voit ni le technicien, ni l'historique, ni les blocages.
class TicketDetailPage extends StatefulWidget {
  const TicketDetailPage({super.key});

  @override
  State<TicketDetailPage> createState() => _TicketDetailPageState();
}

class _TicketDetailPageState extends State<TicketDetailPage> {
  final _comment = TextEditingController();
  final _blockMsg = TextEditingController();

  @override
  void dispose() {
    _comment.dispose();
    _blockMsg.dispose();
    super.dispose();
  }

  Future<void> _onDone(BuildContext context, TicketDetailState s) async {
    final role = context.maybeUser?.role;
    final t = s.ticket;
    switch (s.done) {
      case DetailAction.commented:
        _comment.clear();
        showToast(context, 'Commentaire envoyé');
      case DetailAction.plusOned:
        showToast(context, 'Votre voix est ajoutée');
      case DetailAction.blockMessage:
        _blockMsg.clear();
      case DetailAction.assigned:
        refreshAfterAction(context, technicians: true);
        await showInfoDialog(
          context,
          icon: 'users',
          title: 'Technicien prévenu',
          text:
              '${t?.technician?.name ?? 'Le technicien'} a reçu la notification. Le demandeur est aussi informé.',
        );
      case DetailAction.started:
        refreshAfterAction(context, technicians: true);
        await showInfoDialog(
          context,
          icon: 'play',
          title: 'Intervention commencée',
          text: 'Le demandeur et le responsable sont prévenus.',
        );
      case DetailAction.blocked:
        refreshAfterAction(context);
        await showInfoDialog(
          context,
          icon: 'alert',
          title: 'Responsable prévenu',
          text: 'Il va vous répondre dans la discussion du blocage.',
        );
      case DetailAction.unblocked:
        refreshAfterAction(context);
        await showInfoDialog(
          context,
          icon: 'check',
          title: 'Blocage levé',
          text: (role == UserRole.manager || role == UserRole.admin)
              ? 'Le technicien est prévenu et peut reprendre.'
              : 'Le responsable est prévenu.',
        );
      case DetailAction.closed:
        refreshAfterAction(context, technicians: true);
        await showInfoDialog(
          context,
          icon: 'check',
          title: 'Intervention clôturée',
          text: 'Bravo ! Le demandeur et le responsable sont prévenus.',
        );
      case null:
        break;
    }
    if (!context.mounted) return;
    if (s.done == DetailAction.commented || s.done == DetailAction.plusOned) {
      refreshAfterAction(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final me = context.maybeUser;
    if (me == null) return const SizedBox.shrink();
    return MultiBlocListener(
      listeners: [
        BlocListener<TicketDetailBloc, TicketDetailState>(
          listenWhen: (a, b) => a.notice != b.notice && b.notice != null,
          listener: (context, s) => showToast(context, s.notice!.text),
        ),
        BlocListener<TicketDetailBloc, TicketDetailState>(
          listenWhen: (a, b) => a.doneSeq != b.doneSeq,
          listener: _onDone,
        ),
      ],
      child: BlocBuilder<TicketDetailBloc, TicketDetailState>(
        builder: (context, s) {
          final t = s.ticket;
          Widget body;
          if (t == null) {
            body = s.status == DetailStatus.failure
                ? SafeArea(
                    child: Column(
                      children: [
                        const Padding(
                          padding: EdgeInsets.symmetric(horizontal: 20),
                          child: FxTopBar(title: 'Détail'),
                        ),
                        ErrorState(
                          text:
                              s.failure?.message ??
                              'Panne introuvable. Elle a peut-être été supprimée.',
                          onRetry: () => context.read<TicketDetailBloc>().add(
                            const TicketDetailRequested(),
                          ),
                        ),
                      ],
                    ),
                  )
                : const Center(
                    child: CircularProgressIndicator(color: AppColors.brand),
                  );
            return Scaffold(body: body);
          }
          return Scaffold(
            body: _Content(
              ticket: t,
              me: me,
              busy: s.busy,
              comment: _comment,
              blockMsg: _blockMsg,
            ),
            bottomNavigationBar: _Actions(ticket: t, me: me, busy: s.busy),
          );
        },
      ),
    );
  }
}

class _ManagementHeader extends StatelessWidget {
  const _ManagementHeader({required this.ticket, this.technician = false});
  final Ticket ticket;
  final bool technician;
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      const SizedBox(height: 10),
      FxTopBar(
        title: technician
            ? "Détail de l’intervention"
            : "Détails du signalement",
      ),
      const SizedBox(height: 14),
      Row(
        children: [
          Expanded(
            child: Text(
              ticket.code,
              style: AppText.body(11, color: AppColors.mute),
            ),
          ),
          StatusPill(ticket.status),
        ],
      ),
      const SizedBox(height: 8),
      Text(ticket.title, style: AppText.display(19, weight: FontWeight.w700)),
      const SizedBox(height: 5),
      Row(
        children: [
          const AppIcon('pin', size: 15, color: AppColors.mute),
          const SizedBox(width: 5),
          Expanded(
            child: Text(
              '${ticket.placeName}${ticket.room.isEmpty ? '' : ' · ${ticket.room}'}',
              style: AppText.body(12, color: AppColors.ink2),
            ),
          ),
        ],
      ),
      const SizedBox(height: 18),
      Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          border: Border.all(color: AppColors.line),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Informations du signalement',
              style: AppText.body(14, weight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            _ManagementInfo(label: 'Catégorie', value: ticket.categoryLabel),
            if (ticket.reporterName != null && ticket.reporterName!.isNotEmpty)
              _ManagementInfo(
                label: 'Déclaré par',
                value: ticket.reporterName!,
              ),
            _ManagementInfo(
              label: 'Date de déclaration',
              value: whenLong(ticket.createdAt),
            ),
            _ManagementInfo(
              label: 'Localisation',
              value:
                  '${ticket.placeName}${ticket.room.isEmpty ? '' : ' · ${ticket.room}'}',
            ),
            _ManagementInfo(label: 'Priorité', value: ticket.priority.label),
            if (ticket.description.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(
                ticket.description,
                style: AppText.body(12, color: AppColors.ink2),
              ),
            ],
          ],
        ),
      ),
    ],
  );
}

class _ManagementInfo extends StatelessWidget {
  const _ManagementInfo({required this.label, required this.value});
  final String label, value;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 5),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Text(label, style: AppText.body(11.5, color: AppColors.mute)),
        ),
        const SizedBox(width: 8),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: AppText.body(11.5, weight: FontWeight.w600),
          ),
        ),
      ],
    ),
  );
}

class _Content extends StatelessWidget {
  const _Content({
    required this.ticket,
    required this.me,
    required this.busy,
    required this.comment,
    required this.blockMsg,
  });

  final Ticket ticket;
  final AppUser me;
  final bool busy;
  final TextEditingController comment;
  final TextEditingController blockMsg;

  @override
  Widget build(BuildContext context) {
    final t = ticket;
    final isReporter = me.role == UserRole.reporter;
    final isManager = me.canManageTickets;
    final mineTech =
        me.role == UserRole.technician && t.technician?.id == me.id;
    final canTalk = isManager || mineTech || (isReporter && t.isOwn);
    final bloc = context.read<TicketDetailBloc>();
    final tech = t.technician;
    return SafeArea(
      bottom: false,
      child: PageColumn(
        bottom: 16,
        children: [
          // En gestion, reprendre la fiche compacte de la maquette.
          if (isManager || me.isTechnician)
            _ManagementHeader(ticket: t, technician: me.isTechnician)
          else
            Stack(
              children: [
                Positioned(
                  left: 0,
                  right: 0,
                  top: 6,
                  height: 210,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(isReporter ? 18 : 26),
                    child: CategoryArt(
                      t.categoryArt,
                      radius: isReporter ? 18 : 26,
                    ),
                  ),
                ),
                Positioned(
                  left: 14,
                  top: 20,
                  child: FxIconButton(
                    icon: 'cl',
                    tooltip: 'Retour',
                    onPressed: () =>
                        context.canPop() ? context.pop() : context.go('/home'),
                  ),
                ),
                Positioned(
                  left: 14,
                  top: 186,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.brand,
                      borderRadius: BorderRadius.circular(99),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        AppIcon(t.categoryIcon, size: 14, color: AppColors.ink),
                        const SizedBox(width: 6),
                        Text(
                          t.categoryLabel,
                          style: AppText.body(12.5, weight: FontWeight.w800),
                        ),
                      ],
                    ),
                  ),
                ),
                Column(
                  children: [
                    const SizedBox(height: 182),
                    _MainCard(ticket: t, isReporter: isReporter),
                  ],
                ),
              ],
            ),
          if (t.photos.isNotEmpty || t.photoUrl.isNotEmpty) ...[
            const SectionHeader('Photos'),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                for (final url in t.photos.isNotEmpty ? t.photos : [t.photoUrl])
                  ClipRRect(
                    borderRadius: BorderRadius.circular(16),
                    child: Image.network(
                      url,
                      width: 100,
                      height: 100,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => Container(
                        width: 100,
                        height: 100,
                        color: AppColors.line,
                        child: const Icon(Icons.broken_image_outlined),
                      ),
                    ),
                  ),
              ],
            ),
          ],
          if (t.hasPosition) ...[
            SectionHeader('Position envoyée', hint: t.placeName),
            Text(
              t.latitude != null && t.longitude != null
                  ? 'Latitude : ${t.latitude!.toStringAsFixed(5)} · Longitude : ${t.longitude!.toStringAsFixed(5)}'
                  : 'Position transmise sans coordonnées disponibles.',
              style: AppText.body(13, color: AppColors.ink2),
            ),
          ],
          if (isManager && tech != null) ...[
            const SectionHeader('Technicien'),
            _TechCard(tech: tech, showCapacity: isManager),
          ] else if (isManager) ...[
            const SizedBox(height: 18),
            const _Warn(
              title: 'Pas encore affecté',
              text: 'Choisissez un technicien disponible.',
            ),
          ],
          if (t.block != null)
            _BlockPanel(
              ticket: t,
              me: me,
              controller: blockMsg,
              bloc: bloc,
              busy: busy,
            ),
          if (!isReporter) ...[
            SectionHeader('Historique', hint: '${t.log.length} étapes'),
            _Timeline(log: t.log),
          ],
          if (canTalk) ...[
            SectionHeader(
              'Discussion',
              hint: '${t.comments.length} message(s)',
            ),
            ChatMessages(
              messages: t.comments,
              me: me,
              viewer: me.role,
              emptyText: 'Aucun message. Écrivez le premier.',
            ),
            if (!(t.isClosed && !isReporter))
              ChatInput(
                controller: comment,
                hint: isReporter
                    ? 'Ajouter un commentaire…'
                    : 'Écrire un message…',
                busy: busy,
                onSend: () => bloc.add(TicketCommented(comment.text)),
              ),
            if (isReporter)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: FxChipWrap(
                  chips: [
                    for (final q
                        in t.isClosed
                            ? const [
                                'Toujours pas réparé',
                                'Le problème est revenu',
                              ]
                            : const [
                                'Toujours pas réparé',
                                'Ça empire',
                                'Merci, c’est réglé',
                              ])
                      FxChip(
                        label: q,
                        selected: false,
                        onTap: () => comment.text = q,
                      ),
                  ],
                ),
              ),
          ],
          const SizedBox(height: 24),
        ],
      ),
    );
  }
}

class _MainCard extends StatelessWidget {
  const _MainCard({required this.ticket, required this.isReporter});

  final Ticket ticket;
  final bool isReporter;

  @override
  Widget build(BuildContext context) {
    final t = ticket;
    return FxPanel(
      radius: isReporter ? 16 : 24,
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                t.code,
                style: AppText.body(
                  11.5,
                  weight: FontWeight.w700,
                  color: AppColors.mute,
                  letterSpacing: 0.2,
                ),
              ),
              StatusPill(t.status),
            ],
          ),
          const SizedBox(height: 6),
          Text(t.title, style: AppText.display(20, height: 1.25)),
          if (isReporter) ...[
            const SizedBox(height: 12),
            _Stepper(status: t.status),
          ],
          const SizedBox(height: 12),
          LayoutBuilder(
            builder: (context, c) {
              final lieu = _Meta(
                'Lieu',
                Row(
                  children: [
                    const AppIcon('building', size: 14),
                    const SizedBox(width: 6),
                    Flexible(child: Text(t.placeName, style: _metaStyle)),
                  ],
                ),
              );
              final salle = _Meta(
                'Salle ou endroit',
                Row(
                  children: [
                    const AppIcon('door', size: 14),
                    const SizedBox(width: 6),
                    Flexible(child: Text(t.roomLabel, style: _metaStyle)),
                  ],
                ),
              );
              if (c.maxWidth < 420) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [lieu, const SizedBox(height: 10), salle],
                );
              }
              return Row(
                children: [
                  Expanded(child: lieu),
                  const SizedBox(width: 10),
                  Expanded(child: salle),
                ],
              );
            },
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(child: _Meta('Urgence', PriorityTag(t.priority))),
              const SizedBox(width: 10),
              Expanded(
                child: _Meta(
                  isReporter ? 'Date' : 'Signalé par',
                  Text(
                    isReporter
                        ? whenShort(t.createdAt)
                        : (t.reporterName ?? ''),
                    style: _metaStyle,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            t.description,
            style: AppText.body(14, color: AppColors.ink2, height: 1.5),
          ),
          if (t.duplicateCount > 0) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppColors.brandSoft,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  const AppIcon('users', size: 15),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      '${t.duplicateCount} autres personnes ont signalé la même panne',
                      style: AppText.body(12.5, weight: FontWeight.w600),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

final TextStyle _metaStyle = AppText.body(13, weight: FontWeight.w700);

class _Meta extends StatelessWidget {
  const _Meta(this.label, this.value);

  final String label;
  final Widget value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.bg,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: AppText.body(
              11,
              weight: FontWeight.w600,
              color: AppColors.mute,
            ),
          ),
          const SizedBox(height: 2),
          value,
        ],
      ),
    );
  }
}

/// Les 4 étapes du cycle, vues par le demandeur.
class _Stepper extends StatelessWidget {
  const _Stepper({required this.status});

  final TicketStatus status;

  @override
  Widget build(BuildContext context) {
    final current = TicketStatus.values.indexOf(status);
    return LayoutBuilder(
      builder: (context, c) {
        final cell = c.maxWidth / TicketStatus.values.length;
        return Stack(
          children: [
            Positioned(
              top: 12,
              left: cell / 2,
              right: cell / 2,
              child: Row(
                children: [
                  for (var i = 0; i < TicketStatus.values.length - 1; i++)
                    Expanded(
                      child: Container(
                        height: 2,
                        color: i < current
                            ? AppColors.ink
                            : AppColors.trackGrey,
                      ),
                    ),
                ],
              ),
            ),
            Row(
              children: [
                for (final (i, st) in TicketStatus.values.indexed)
                  Expanded(
                    child: Column(
                      children: [
                        Container(
                          width: 26,
                          height: 26,
                          decoration: BoxDecoration(
                            color: i < current
                                ? AppColors.ink
                                : (i == current
                                      ? AppColors.brand
                                      : Colors.white),
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: i <= current
                                  ? AppColors.ink
                                  : AppColors.trackGrey,
                              width: 2,
                            ),
                          ),
                          child: Center(
                            child: i < current
                                ? const AppIcon(
                                    'check',
                                    size: 13,
                                    color: AppColors.brand,
                                    strokeWidth: 3,
                                  )
                                : Text(
                                    '${i + 1}',
                                    style: AppText.body(
                                      11.5,
                                      weight: FontWeight.w800,
                                      color: i == current
                                          ? AppColors.ink
                                          : AppColors.mute,
                                    ),
                                  ),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          st.label,
                          style: AppText.body(
                            11,
                            weight: i == current
                                ? FontWeight.w800
                                : FontWeight.w600,
                            color: i <= current
                                ? AppColors.ink
                                : AppColors.mute,
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ],
        );
      },
    );
  }
}

class _TechCard extends StatelessWidget {
  const _TechCard({required this.tech, required this.showCapacity});

  final TechRef tech;
  final bool showCapacity;

  @override
  Widget build(BuildContext context) {
    return FxPanel(
      radius: 18,
      padding: const EdgeInsets.all(12),
      child: Row(
        children: [
          FxAvatar(tech.name, size: 44),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  tech.name,
                  style: AppText.body(14, weight: FontWeight.w700),
                ),
                Text(
                  tech.specialties.isEmpty
                      ? 'Technicien'
                      : tech.specialties.join(' · '),
                  style: AppText.body(12.5, color: AppColors.ink2),
                ),
              ],
            ),
          ),
          if (showCapacity)
            Flexible(
              child: CapacityLabel(activeCount: tech.activeCount, max: 3),
            ),
        ],
      ),
    );
  }
}

class _Warn extends StatelessWidget {
  const _Warn({required this.title, required this.text});

  final String title;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF6E5),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFFFD98A)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const AppIcon('alert', size: 18, color: Color(0xFF9A5B00)),
              const SizedBox(width: 8),
              Text(
                title,
                style: AppText.body(
                  13.5,
                  weight: FontWeight.w800,
                  color: const Color(0xFF9A5B00),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(text, style: AppText.body(13.5)),
        ],
      ),
    );
  }
}

class _BlockPanel extends StatelessWidget {
  const _BlockPanel({
    required this.ticket,
    required this.me,
    required this.controller,
    required this.bloc,
    required this.busy,
  });

  final Ticket ticket;
  final AppUser me;
  final TextEditingController controller;
  final TicketDetailBloc bloc;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    final b = ticket.block!;
    final isManager = me.canManageTickets;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionHeader('Blocage', hint: b.reasonLabel),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppColors.badSoft,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: AppColors.badBorder),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const AppIcon('alert', size: 22, color: AppColors.bad),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          b.reasonLabel,
                          style: AppText.body(14, weight: FontWeight.w800),
                        ),
                        Text(
                          b.note,
                          style: AppText.body(13, color: AppColors.ink2),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              ChatMessages(
                messages: b.thread,
                me: me,
                viewer: me.role,
                emptyText: 'Aucun message pour le moment.',
              ),
              ChatInput(
                controller: controller,
                hint: 'Écrire au ${isManager ? 'technicien' : 'responsable'}…',
                busy: busy,
                onSend: () => bloc.add(BlockMessageSent(controller.text)),
              ),
              const SizedBox(height: 10),
              FxButton(
                label: isManager
                    ? 'Lever le blocage'
                    : 'Problème réglé, je reprends',
                icon: isManager ? 'check' : null,
                small: true,
                expand: true,
                style: isManager ? FxButtonStyle.ok : FxButtonStyle.ghost,
                loading: busy,
                onPressed: () => bloc.add(const TicketUnblocked()),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _Timeline extends StatelessWidget {
  const _Timeline({required this.log});

  final List<LogEntry> log;

  Color _color(String kind) => switch (kind) {
    'new' => AppColors.ink,
    'assigned' => AppColors.grey,
    'in_progress' || 'unblocked' => AppColors.brand,
    'closed' => AppColors.ok,
    'blocked' => AppColors.bad,
    _ => AppColors.grey,
  };

  @override
  Widget build(BuildContext context) {
    final items = log.reversed.toList();
    return FxPanel(
      radius: 20,
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      child: Column(
        children: [
          for (final (i, l) in items.indexed)
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Column(
                    children: [
                      Container(
                        width: 18,
                        height: 18,
                        margin: const EdgeInsets.only(top: 1),
                        decoration: BoxDecoration(
                          color: _color(l.kind),
                          shape: BoxShape.circle,
                        ),
                        child: Center(
                          child: AppIcon(
                            l.kind == 'blocked' ? 'alert' : 'check',
                            size: 11,
                            strokeWidth: 3,
                            color:
                                (l.kind == 'in_progress' ||
                                    l.kind == 'unblocked')
                                ? AppColors.ink
                                : Colors.white,
                          ),
                        ),
                      ),
                      if (i < items.length - 1)
                        Expanded(
                          child: Container(width: 2, color: AppColors.line),
                        ),
                    ],
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Padding(
                      padding: EdgeInsets.only(
                        bottom: i < items.length - 1 ? 14 : 0,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            l.text,
                            style: AppText.body(13.5, weight: FontWeight.w700),
                          ),
                          Text(
                            '${l.who} · ${whenLong(l.createdAt)}',
                            style: AppText.body(12, color: AppColors.mute),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

/// Barre du bas : le bouton d'action de ce rôle sur cette panne.
class _Actions extends StatelessWidget {
  const _Actions({required this.ticket, required this.me, required this.busy});

  final Ticket ticket;
  final AppUser me;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    final t = ticket;
    final bloc = context.read<TicketDetailBloc>();
    final mineTech =
        me.role == UserRole.technician && t.technician?.id == me.id;
    final children = <Widget>[];
    if (me.canManageTickets && !t.isClosed) {
      children.add(
        FxButton(
          label: t.technician == null
              ? 'Affecter à un technicien'
              : 'Réaffecter',
          icon: 'users',
          expand: true,
          loading: busy,
          onPressed: () => showAssignSheet(
            context,
            bloc: bloc,
            technicians: context.read<TechniciansBloc>(),
            ticket: t,
          ),
        ),
      );
    }
    if (mineTech && t.status == TicketStatus.assigned) {
      children.add(
        FxButton(
          label: 'Commencer l’intervention',
          icon: 'play',
          expand: true,
          loading: busy,
          onPressed: () => bloc.add(const TicketStarted()),
        ),
      );
    }
    if (mineTech && t.status == TicketStatus.inProgress) {
      if (!t.isBlocked) {
        children.add(
          FxButton(
            label: 'Blocage',
            icon: 'alert',
            style: FxButtonStyle.ghost,
            expand: true,
            onPressed: () => showBlockSheet(context, bloc: bloc),
          ),
        );
      }
      children.add(
        FxButton(
          label: 'Clôturer',
          icon: 'check',
          style: FxButtonStyle.ok,
          expand: true,
          onPressed: () => showCloseSheet(context, bloc: bloc, ticket: t),
        ),
      );
    }
    if (me.role == UserRole.reporter && !t.isOwn && !t.isClosed) {
      children.add(
        FxButton(
          label: 'Moi aussi, c’est le même problème',
          icon: 'plus',
          style: FxButtonStyle.dark,
          expand: true,
          loading: busy,
          onPressed: () => bloc.add(const TicketPlusOned()),
        ),
      );
    }
    if (children.isEmpty) return const SizedBox.shrink();
    return ActionBar(children: children);
  }
}
