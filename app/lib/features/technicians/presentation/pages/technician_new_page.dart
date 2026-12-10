import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/shell/management_frame.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text.dart';
import '../../../../core/widgets/fx_button.dart';
import '../../../../core/widgets/fx_chip.dart';
import '../../../../core/widgets/fx_field.dart';
import '../../../../core/widgets/fx_overlays.dart';
import '../../domain/entities/technician.dart';
import '../bloc/technicians_bloc.dart';

Future<Technician?> showTechnicianCreationSheet(BuildContext context) async {
  final bloc = context.read<TechniciansBloc>();
  final technician = await showFxSheet<Technician>(
    context,
    builder: (_) => BlocProvider.value(
      value: bloc,
      child: const TechnicianNewPage(sheet: true),
    ),
  );
  if (technician == null || !context.mounted) return technician;
  await showFxDialog<void>(
    context,
    icon: 'check',
    title: 'Technicien créé',
    text: technician.temporaryPassword == null
        ? '${technician.name} a été créé, mais le serveur n’a pas renvoyé de mot de passe.'
        : '${technician.name} peut se connecter avec son e-mail et le mot de passe provisoire : ${technician.temporaryPassword}\n\nNotez-le maintenant : il ne sera plus affiché.',
    ok: true,
    actions: (ctx) => [
      FxButton(
        label: 'Terminé',
        expand: true,
        onPressed: () => Navigator.of(ctx).pop(),
      ),
    ],
  );
  return technician;
}

class TechnicianNewPage extends StatefulWidget {
  const TechnicianNewPage({super.key, this.sheet = false});
  final bool sheet;
  @override
  State<TechnicianNewPage> createState() => _TechnicianNewPageState();
}

class _TechnicianNewPageState extends State<TechnicianNewPage> {
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _specs = <String>{};
  bool _pending = false;
  bool _busy = false;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !_busy,
    child: MultiBlocListener(
      listeners: [
        BlocListener<TechniciansBloc, TechniciansState>(
          listenWhen: (a, b) => b.notice != null && a.notice != b.notice,
          listener: (context, s) {
            if (_pending) {
              setState(() => _busy = false);
              showToastRoot(s.notice!.text);
            }
          },
        ),
        BlocListener<TechniciansBloc, TechniciansState>(
          listenWhen: (a, b) => a.created != b.created && b.created != null,
          listener: (context, s) async {
            if (!_pending) return;
            final technician = s.created!;
            if (widget.sheet) {
              Navigator.of(context).pop(technician);
              return;
            }
            await showFxDialog<void>(
              context,
              icon: 'check',
              title: 'Technicien créé',
              text:
                  'Mot de passe provisoire : ${technician.temporaryPassword ?? "non disponible"}',
              ok: true,
              actions: (ctx) => [
                FxButton(
                  label: 'Terminé',
                  expand: true,
                  onPressed: () => Navigator.of(ctx).pop(),
                ),
              ],
            );
            if (context.mounted) {
              context.pushReplacement('/technicians/${technician.id}');
            }
          },
        ),
      ],
      child: BlocBuilder<TechniciansBloc, TechniciansState>(
        builder: (context, state) {
          final errors = _pending
              ? state.fieldErrors
              : const <String, String>{};
          final content = Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (widget.sheet)
                const SheetTitle('Nouveau technicien')
              else
                const ManagementTopBar(title: 'Nouveau technicien'),
              const FieldLabel('Nom complet', compact: true),
              FxField(
                compact: true,
                hint: 'Nom complet',
                controller: _name,
                errorText: errors['name'],
              ),
              const FieldLabel('Adresse e-mail', compact: true),
              FxField(
                compact: true,
                hint: 'prenom.nom@campus.bf',
                controller: _email,
                keyboardType: TextInputType.emailAddress,
                errorText: errors['email'],
              ),
              const FieldLabel('Spécialités', compact: true),
              FxChipWrap(
                chips: [
                  for (final sp in kSpecialties)
                    FxChip(
                      compact: true,
                      label: sp,
                      selected: _specs.contains(sp),
                      onTap: () => setState(
                        () => _specs.contains(sp)
                            ? _specs.remove(sp)
                            : _specs.add(sp),
                      ),
                    ),
                ],
              ),
              if (errors['specialties'] != null)
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(
                    errors['specialties']!,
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
                      onPressed: _busy
                          ? null
                          : () => Navigator.of(context).pop(),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: FxButton(
                      label: _busy ? 'Création…' : 'Créer',
                      height: 44,
                      expand: true,
                      onPressed: _busy
                          ? null
                          : () {
                              setState(() {
                                _pending = true;
                                _busy = true;
                              });
                              context.read<TechniciansBloc>().add(
                                TechnicianCreated(
                                  name: _name.text,
                                  email: _email.text,
                                  specialties: _specs.toList(),
                                ),
                              );
                            },
                    ),
                  ),
                ],
              ),
            ],
          );
          return widget.sheet
              ? content
              : Scaffold(
                  body: SafeArea(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.all(20),
                      child: content,
                    ),
                  ),
                );
        },
      ),
    ),
  );
}
