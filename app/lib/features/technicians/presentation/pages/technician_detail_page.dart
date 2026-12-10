import '../../../../core/shell/management_frame.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../app_constants.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text.dart';
import '../../../../core/utils/format.dart';
import '../../../../core/widgets/fx_button.dart';
import '../../../../core/widgets/fx_chip.dart';
import '../../../../core/widgets/fx_layout.dart';
import '../../../../core/widgets/fx_overlays.dart';
import '../../../../core/widgets/fx_states.dart';
import '../../../auth/presentation/bloc/auth_bloc.dart';
import '../../../notifications/presentation/bloc/notifications_bloc.dart'
    show LoadStatus;
import '../../../tickets/presentation/widgets/manager_ticket_tile.dart';
import '../bloc/technicians_bloc.dart';

/// Fiche d'un technicien : charge, interventions en cours et terminées, retrait du rôle.
class TechnicianDetailPage extends StatefulWidget {
  const TechnicianDetailPage({super.key, required this.id});

  final String id;

  @override
  State<TechnicianDetailPage> createState() => _TechnicianDetailPageState();
}

class _TechnicianDetailPageState extends State<TechnicianDetailPage> {
  int _tab = 0;
  bool _pending = false;

  @override
  void initState() {
    super.initState();
    context.read<TechniciansBloc>().add(TechnicianOpened(widget.id));
  }

  Future<void> _demote(BuildContext context, String name, int active) async {
    if (active > 0) {
      await showInfoDialog(
        context,
        icon: 'alert',
        title: 'Retirer le rôle ?',
        text:
            '$name a encore $active intervention${active > 1 ? 's' : ''} active${active > 1 ? 's' : ''}. Réaffectez-les d’abord.',
        ok: false,
      );
      return;
    }
    final ok = await confirmDialog(
      context,
      icon: 'alert',
      title: 'Retirer le rôle ?',
      text: '$name redeviendra simple demandeur.',
      confirmLabel: 'Retirer',
    );
    if (ok && context.mounted) {
      _pending = true;
      context.read<TechniciansBloc>().add(
        UserRoleChanged(userId: widget.id, userName: name, role: 'reporter'),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return MultiBlocListener(
      listeners: [
        BlocListener<TechniciansBloc, TechniciansState>(
          listenWhen: (a, b) => b.notice != null && a.notice != b.notice,
          listener: (context, s) {
            if (_pending) showToastRoot(s.notice!.text);
          },
        ),
        BlocListener<TechniciansBloc, TechniciansState>(
          listenWhen: (a, b) => a.roleChangedSeq != b.roleChangedSeq,
          listener: (context, s) {
            if (_pending && context.canPop()) context.pop();
          },
        ),
      ],
      child: Scaffold(
        body: SafeArea(
          child: BlocBuilder<TechniciansBloc, TechniciansState>(
            builder: (context, s) {
              final d = s.detail;
              if (s.detailStatus == LoadStatus.failure) {
                return PageColumn(
                  max: 760,
                  children: [
                    const ManagementTopBar(title: 'Technicien'),
                    ErrorState(
                      text: 'Impossible de charger ce technicien.',
                      onRetry: () => context.read<TechniciansBloc>().add(
                        TechnicianOpened(widget.id),
                      ),
                    ),
                  ],
                );
              }
              if (d == null || d.technician.id != widget.id) {
                return const PageColumn(
                  max: 760,
                  children: [
                    ManagementTopBar(title: 'Technicien'),
                    SkeletonCard(),
                    SkeletonCard(),
                  ],
                );
              }
              final t = d.technician;
              final list = _tab == 0 ? d.current : d.done;
              return PageColumn(
                max: 760,
                children: [
                  const ManagementTopBar(title: 'Technicien'),
                  const SizedBox(height: 16),
                  FxPanel(
                    radius: 12,
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              width: 46,
                              height: 46,
                              alignment: Alignment.center,
                              decoration: const BoxDecoration(
                                color: Color(0xffFFF3CD),
                                shape: BoxShape.circle,
                              ),
                              child: Text(
                                initialsOf(t.name).toUpperCase(),
                                style: AppText.body(
                                  15,
                                  weight: FontWeight.w700,
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    t.name,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: AppText.body(
                                      15,
                                      weight: FontWeight.w700,
                                    ),
                                  ),
                                  Text(
                                    t.specialtiesText,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: AppText.body(
                                      11,
                                      color: AppColors.mute,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const Divider(height: 22),
                        Text(
                          'Informations',
                          style: AppText.body(13, weight: FontWeight.w700),
                        ),
                        const SizedBox(height: 8),
                        _InfoRow(label: 'E-mail', value: t.email),
                        _InfoRow(
                          label: 'Spécialités',
                          value: t.specialtiesText,
                        ),
                        _InfoRow(
                          label: 'Charge',
                          value: '${t.activeCount}/$kMaxActive',
                        ),
                        _InfoRow(label: 'Depuis', value: t.since),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  FxSegmented(
                    labels: [
                      'En cours (${d.current.length})',
                      'Terminées (${d.done.length})',
                    ],
                    index: _tab,
                    onChanged: (i) => setState(() => _tab = i),
                  ),
                  const SizedBox(height: 10),
                  if (list.isEmpty)
                    const EmptyState(
                      title: 'Rien ici',
                      text: 'Aucune intervention dans cette liste.',
                    )
                  else
                    Column(
                      children: [
                        for (final ticket in list)
                          ManagerTicketTile(ticket: ticket, intervention: true),
                      ],
                    ),
                  const SizedBox(height: 16),
                  if (context.watch<AuthBloc>().state case AuthLoggedIn(
                    user: final user,
                  ) when user.isAdmin)
                    FxButton(
                      label: 'Retirer le rôle de technicien',
                      style: FxButtonStyle.ghost,
                      expand: true,
                      onPressed: () => _demote(context, t.name, t.activeCount),
                    ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.label, required this.value});
  final String label, value;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 5),
    child: Row(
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
