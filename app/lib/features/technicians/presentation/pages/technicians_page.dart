import '../../../../core/shell/management_frame.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/responsive/responsive.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../../../core/widgets/fx_field.dart';
import '../../../../core/widgets/fx_layout.dart';
import '../../../../core/widgets/fx_states.dart';
import '../../../notifications/presentation/bloc/notifications_bloc.dart'
    show LoadStatus;
import '../../domain/entities/technician.dart';
import '../bloc/technicians_bloc.dart';
import 'technician_new_page.dart';

/// Liste des techniciens avec leur charge (3 interventions actives au maximum).
class TechniciansPage extends StatefulWidget {
  const TechniciansPage({super.key});

  @override
  State<TechniciansPage> createState() => _TechniciansPageState();
}

class _TechniciansPageState extends State<TechniciansPage> {
  String _q = '';

  @override
  void initState() {
    super.initState();
    context.read<TechniciansBloc>().add(const TechniciansRequested());
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: BlocBuilder<TechniciansBloc, TechniciansState>(
          builder: (context, s) {
            final q = _q.trim().toLowerCase();
            final list = [
              for (final t in s.technicians)
                if (q.isEmpty || t.name.toLowerCase().contains(q)) t,
            ];
            return PageColumn(
              max: 1100,
              children: [
                const ManagementTopBar(title: 'Techniciens'),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: FxSearchField(
                        hint: 'Rechercher...',
                        compact: true,
                        onChanged: (v) => setState(() => _q = v),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Material(
                      color: AppColors.brand,
                      borderRadius: BorderRadius.circular(12),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(12),
                        onTap: () => showTechnicianCreationSheet(context),
                        child: const SizedBox(
                          width: 43,
                          height: 43,
                          child: Icon(LucideIcons.plus, size: 21),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Techniciens',
                        style: AppText.body(13, weight: FontWeight.w700),
                      ),
                    ),
                    Text(
                      '${list.length} résultat${list.length > 1 ? 's' : ''}',
                      style: AppText.body(11, color: AppColors.mute),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                if (s.status == LoadStatus.loading && s.technicians.isEmpty)
                  const SkeletonCard()
                else if (s.status == LoadStatus.failure &&
                    s.technicians.isEmpty)
                  ErrorState(
                    onRetry: () => context.read<TechniciansBloc>().add(
                      const TechniciansRequested(),
                    ),
                  )
                else if (list.isEmpty)
                  const EmptyState(
                    title: 'Aucun technicien',
                    text: 'Créez le premier avec le bouton +.',
                    icon: 'users',
                  )
                else
                  GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    gridDelegate: gridDelegate(
                      columns: context.gridColumns,
                      mainAxisExtent: 68,
                      spacing: 10,
                    ),
                    itemCount: list.length,
                    itemBuilder: (_, i) => _TechCard(tech: list[i]),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _TechCard extends StatelessWidget {
  const _TechCard({required this.tech});

  final Technician tech;

  @override
  Widget build(BuildContext context) => Material(
    color: Colors.white,
    borderRadius: BorderRadius.circular(12),
    child: InkWell(
      onTap: () => context.push('/technicians/${tech.id}'),
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          border: Border.all(color: AppColors.line),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: const Color(0xfff4f4f5),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(
                LucideIcons.userRound,
                size: 22,
                color: Color(0xff52525b),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    tech.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.body(14, weight: FontWeight.w700),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    tech.email,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.body(11, color: AppColors.mute),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            const Icon(
              LucideIcons.chevronRight,
              size: 18,
              color: AppColors.mute,
            ),
          ],
        ),
      ),
    ),
  );
}
