import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text.dart';
import '../../../../core/widgets/fx_avatar.dart';
import '../../../../core/widgets/fx_button.dart';
import '../../../../core/widgets/fx_chip.dart';
import '../../../../core/widgets/fx_field.dart';
import '../../../../core/widgets/fx_layout.dart';
import '../../../../core/widgets/fx_overlays.dart';
import '../../../../app_constants.dart';
import '../../../technicians/domain/entities/technician.dart';
import '../../../technicians/presentation/bloc/technicians_bloc.dart';
import '../../domain/entities/ticket.dart';
import '../../../notifications/presentation/bloc/notifications_bloc.dart'
    show LoadStatus;
import '../bloc/ticket_detail_bloc.dart';

/// Feuille « Affecter » : la liste des techniciens, les occupés sont grisés.
Future<void> showAssignSheet(
  BuildContext context, {
  required TicketDetailBloc bloc,
  required TechniciansBloc technicians,
  required Ticket ticket,
}) {
  technicians.add(const TechniciansRequested());
  return showFxSheet<void>(
    context,
    builder: (sheetContext) => BlocBuilder<TechniciansBloc, TechniciansState>(
      bloc: technicians,
      builder: (context, s) {
        final list = s.technicians;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SheetTitle(
              'Affecter ${ticket.code}',
              subtitle: '${ticket.title} · ${ticket.placeName}',
            ),
            if (list.isEmpty && s.status != LoadStatus.loaded)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 20),
                child: Center(
                  child: CircularProgressIndicator(color: AppColors.brand),
                ),
              )
            else
              for (final u in list)
                _TechOption(
                  tech: u,
                  current: ticket.technician?.id == u.id,
                  onTap: () {
                    Navigator.of(sheetContext).pop();
                    bloc.add(TicketAssigned(u.id));
                  },
                ),
            const SizedBox(height: 4),
            Text(
              'Un technicien occupé a déjà $kMaxActive interventions actives.',
              style: AppText.body(12.5, color: AppColors.mute),
            ),
          ],
        );
      },
    ),
  );
}

class _TechOption extends StatelessWidget {
  const _TechOption({
    required this.tech,
    required this.current,
    required this.onTap,
  });

  final Technician tech;
  final bool current;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ok = tech.isAvailable || current;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Opacity(
        opacity: ok ? 1 : 0.5,
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: ok ? onTap : null,
          child: Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: AppColors.line, width: 2),
            ),
            child: Row(
              children: [
                FxAvatar(tech.name, size: 42),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${tech.name}${current ? ' · actuel' : ''}',
                        style: AppText.body(14, weight: FontWeight.w700),
                      ),
                      Text(
                        tech.specialtiesText,
                        style: AppText.body(12.5, color: AppColors.ink2),
                      ),
                    ],
                  ),
                ),
                Flexible(
                  child: CapacityLabel(
                    activeCount: tech.activeCount,
                    max: tech.maxActive,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Feuille « Signaler un blocage » : une raison parmi 6 et une explication.
Future<void> showBlockSheet(
  BuildContext context, {
  required TicketDetailBloc bloc,
}) {
  return showFxSheet<void>(context, builder: (_) => _BlockSheet(bloc: bloc));
}

class _BlockSheet extends StatefulWidget {
  const _BlockSheet({required this.bloc});

  final TicketDetailBloc bloc;

  @override
  State<_BlockSheet> createState() => _BlockSheetState();
}

class _BlockSheetState extends State<_BlockSheet> {
  String _reason = '';
  final _note = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<TicketDetailBloc, TicketDetailState>(
      bloc: widget.bloc,
      listenWhen: (a, b) =>
          a.doneSeq != b.doneSeq && b.done == DetailAction.blocked,
      listener: (context, _) => Navigator.of(context).pop(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SheetTitle(
            'Signaler un blocage',
            subtitle:
                'Le responsable est prévenu. Le statut reste « En cours ».',
          ),
          const FieldLabel('Raison', compact: true),
          FxChipWrap(
            chips: [
              for (final e in kBlockReasons.entries)
                FxChip(
                  compact: true,
                  label: e.value,
                  selected: _reason == e.key,
                  onTap: () => setState(() => _reason = e.key),
                ),
            ],
          ),
          const FieldLabel('Explication', compact: true),
          FxField(
            hint: 'Que se passe-t-il ?',
            controller: _note,
            maxLines: 3,
            compact: true,
          ),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                _error!,
                style: AppText.body(12, color: AppColors.error),
              ),
            ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: FxButton(
                  label: 'Annuler',
                  height: 44,
                  style: FxButtonStyle.ghost,
                  expand: true,
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: FxButton(
                  label: 'Envoyer',
                  height: 44,
                  style: FxButtonStyle.dark,
                  expand: true,
                  onPressed: () {
                    if (_reason.isEmpty || _note.text.trim().isEmpty) {
                      setState(
                        () => _error =
                            'Choisissez une raison et ajoutez une explication.',
                      );
                      return;
                    }
                    setState(() => _error = null);
                    widget.bloc.add(
                      TicketBlocked(reason: _reason, note: _note.text.trim()),
                    );
                  },
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Feuille « Clôturer » : ce qui a été fait.
Future<void> showCloseSheet(
  BuildContext context, {
  required TicketDetailBloc bloc,
  required Ticket ticket,
}) {
  return showFxSheet<void>(
    context,
    builder: (_) => _CloseSheet(bloc: bloc, ticket: ticket),
  );
}

class _CloseSheet extends StatefulWidget {
  const _CloseSheet({required this.bloc, required this.ticket});

  final TicketDetailBloc bloc;
  final Ticket ticket;

  @override
  State<_CloseSheet> createState() => _CloseSheetState();
}

class _CloseSheetState extends State<_CloseSheet> {
  final _note = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<TicketDetailBloc, TicketDetailState>(
      bloc: widget.bloc,
      listenWhen: (a, b) =>
          a.doneSeq != b.doneSeq && b.done == DetailAction.closed,
      listener: (context, _) => Navigator.of(context).pop(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SheetTitle(
            'Clôturer l’intervention',
            subtitle: '${widget.ticket.code} · ${widget.ticket.title}',
          ),
          FxField(
            hint: 'Qu’avez-vous fait ? Ex. Lampe remplacée.',
            controller: _note,
            maxLines: 3,
            compact: true,
          ),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                _error!,
                style: AppText.body(12, color: AppColors.error),
              ),
            ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: FxButton(
                  label: 'Annuler',
                  height: 44,
                  style: FxButtonStyle.ghost,
                  expand: true,
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: FxButton(
                  label: 'Clôturer',
                  height: 44,
                  style: FxButtonStyle.ok,
                  expand: true,
                  onPressed: () {
                    if (_note.text.trim().isEmpty) {
                      setState(
                        () => _error = 'Indiquez ce que vous avez fait.',
                      );
                      return;
                    }
                    setState(() => _error = null);
                    widget.bloc.add(TicketClosed(_note.text.trim()));
                  },
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
