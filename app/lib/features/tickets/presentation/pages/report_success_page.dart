import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text.dart';
import '../../../../core/widgets/fx_button.dart';
import '../../../../core/widgets/fx_overlays.dart';
import '../../../../core/widgets/success_burst.dart';
import '../widgets/status_pill.dart';
import '../../domain/entities/ticket.dart';

/// Page « Signalement envoyé » : coche animée, numéro, retour à l'accueil.
class ReportSuccessPage extends StatefulWidget {
  const ReportSuccessPage({
    super.key,
    required this.ticketId,
    required this.code,
  });

  final String ticketId;
  final String code;

  @override
  State<ReportSuccessPage> createState() => _ReportSuccessPageState();
}

class _ReportSuccessPageState extends State<ReportSuccessPage> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      showInfoDialog(
        context,
        icon: 'send',
        title: 'Signalement envoyé',
        text:
            'Le responsable a été prévenu. Vous serez notifié à chaque étape.',
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 28),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const SuccessBurst(),
                  const SizedBox(height: 18),
                  Text(
                    'Signalement envoyé',
                    style: AppText.display(24, weight: FontWeight.w800),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'Le responsable va l’affecter à un technicien. Vous serez prévenu à chaque étape.',
                    textAlign: TextAlign.center,
                    style: AppText.body(
                      14.5,
                      color: AppColors.ink2,
                      height: 1.45,
                    ),
                  ),
                  const SizedBox(height: 12),
                  FxPill(
                    label: '${widget.code} · ${TicketStatus.fresh.label}',
                    color: AppColors.ink,
                  ),
                  const SizedBox(height: 26),
                  FxButton(
                    label: 'Retour à l’accueil',
                    expand: true,
                    onPressed: () => context.go('/home'),
                  ),
                  const SizedBox(height: 10),
                  FxButton(
                    label: 'Voir mon signalement',
                    style: FxButtonStyle.ghost,
                    expand: true,
                    onPressed: () =>
                        context.pushReplacement('/ticket/${widget.ticketId}'),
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
