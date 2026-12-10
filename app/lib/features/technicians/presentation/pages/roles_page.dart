import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/responsive/responsive.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text.dart';
import '../../../../core/widgets/fx_avatar.dart';
import '../../../../core/widgets/fx_button.dart';
import '../../../../core/widgets/fx_field.dart';
import '../../../../core/widgets/fx_layout.dart';
import '../../../../core/widgets/fx_overlays.dart';
import '../../../../core/widgets/fx_states.dart';
import '../../../../core/utils/format.dart';
import '../../../tickets/presentation/widgets/status_pill.dart';
import '../../../notifications/presentation/bloc/notifications_bloc.dart'
    show LoadStatus;
import '../bloc/technicians_bloc.dart';

/// Gestion des rôles : passer un demandeur en technicien.
class RolesPage extends StatefulWidget {
  const RolesPage({super.key});

  @override
  State<RolesPage> createState() => _RolesPageState();
}

class _RolesPageState extends State<RolesPage> {
  String _q = '';
  bool _pending = false;

  @override
  void initState() {
    super.initState();
    context.read<TechniciansBloc>().add(const TechniciansRequested());
  }

  Future<void> _promote(BuildContext context, String id, String name) async {
    final ok = await confirmDialog(
      context,
      icon: 'users',
      title: 'Passer en technicien ?',
      text:
          '${firstName(name)} pourra recevoir des interventions (3 actives au maximum).',
      confirmLabel: 'Confirmer',
    );
    if (ok && context.mounted) {
      _pending = true;
      context.read<TechniciansBloc>().add(
        UserRoleChanged(userId: id, userName: name, role: 'technician'),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<TechniciansBloc, TechniciansState>(
      listenWhen: (a, b) => b.notice != null && a.notice != b.notice,
      listener: (context, s) {
        if (_pending) showToastRoot(s.notice!.text);
      },
      child: Scaffold(
        body: SafeArea(
          child: BlocBuilder<TechniciansBloc, TechniciansState>(
            builder: (context, s) {
              final q = _q.trim().toLowerCase();
              final list = [
                for (final p in s.people)
                  if (q.isEmpty || p.name.toLowerCase().contains(q)) p,
              ];
              return PageColumn(
                max: 1100,
                children: [
                  const FxTopBar(title: 'Gestion des rôles'),
                  const SubText(
                    'Un compte créé par inscription est un demandeur. Vous pouvez en faire un technicien.',
                  ),
                  FxSearchField(
                    hint: 'Chercher une personne…',
                    onChanged: (v) => setState(() => _q = v),
                  ),
                  const SizedBox(height: 12),
                  if (s.status == LoadStatus.loading && s.people.isEmpty)
                    const SkeletonCard()
                  else if (s.status == LoadStatus.failure && s.people.isEmpty)
                    ErrorState(
                      onRetry: () => context.read<TechniciansBloc>().add(
                        const TechniciansRequested(),
                      ),
                    )
                  else if (list.isEmpty)
                    const EmptyState(
                      title: 'Personne introuvable',
                      text: 'Essayez un autre nom.',
                      icon: 'users',
                    )
                  else
                    GridView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      gridDelegate: gridDelegate(
                        columns: context.gridColumns,
                        mainAxisExtent: 76,
                        spacing: 10,
                      ),
                      itemCount: list.length,
                      itemBuilder: (_, i) {
                        final p = list[i];
                        return Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(color: AppColors.line),
                          ),
                          child: Row(
                            children: [
                              FxAvatar(p.name, size: 44),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      p.name,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: AppText.body(
                                        14.5,
                                        weight: FontWeight.w800,
                                      ),
                                    ),
                                    Text(
                                      p.email,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: AppText.body(
                                        12.5,
                                        color: AppColors.ink2,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 8),
                              if (p.isTechnician)
                                const FxPill(
                                  label: 'Technicien',
                                  color: AppColors.grey,
                                )
                              else
                                FxButton(
                                  label: 'Technicien',
                                  small: true,
                                  style: FxButtonStyle.dark,
                                  onPressed: () =>
                                      _promote(context, p.id, p.name),
                                ),
                            ],
                          ),
                        );
                      },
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
