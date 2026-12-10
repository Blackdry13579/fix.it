import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/icons/app_icon.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text.dart';
import '../../../../core/utils/format.dart';
import '../../../../core/widgets/fx_layout.dart';
import '../../../../core/widgets/fx_overlays.dart';
import '../../../../core/widgets/fx_states.dart';
import '../../../profile/presentation/cubit/settings_cubit.dart';
import '../../domain/entities/app_notification.dart';
import '../bloc/notifications_bloc.dart';

class NotificationsPage extends StatelessWidget {
  const NotificationsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final t = context.watch<SettingsCubit>().state.t;
    return Scaffold(
      body: SafeArea(
        child: BlocConsumer<NotificationsBloc, NotificationsState>(
          listenWhen: (previous, current) =>
              previous.notice?.id != current.notice?.id &&
              current.notice != null,
          listener: (context, state) => showToastRoot(state.notice!.text),
          builder: (context, s) {
            final loading = s.status == LoadStatus.loading && s.items.isEmpty;
            return PageColumn(
              children: [
                FxTopBar(
                  title: t('Notifications'),
                  right: s.unreadCount > 0
                      ? TextButton(
                          onPressed: () => context
                              .read<NotificationsBloc>()
                              .add(const NotificationsAllRead()),
                          child: Text(
                            t('Tout lire'),
                            style: AppText.body(13, weight: FontWeight.w700),
                          ),
                        )
                      : null,
                ),
                const SizedBox(height: 8),
                if (loading)
                  for (var i = 0; i < 4; i++)
                    const Padding(
                      padding: EdgeInsets.only(bottom: 10),
                      child: SkeletonBox(height: 64, radius: 18),
                    )
                else if (s.status == LoadStatus.failure && s.items.isEmpty)
                  ErrorState(
                    text: t('Impossible de charger vos notifications.'),
                    title: t('Pas de connexion'),
                    retryLabel: t('Réessayer'),
                    onRetry: () => context.read<NotificationsBloc>().add(
                      const NotificationsRequested(),
                    ),
                  )
                else if (s.items.isEmpty)
                  EmptyState(
                    title: t('Tout est à jour'),
                    text: t('Vous n’avez aucune notification.'),
                    icon: 'bell',
                    bubbleColor: const Color(0xFFFFF3CC),
                  )
                else
                  for (final n in s.items) _NotificationTile(n),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _NotificationTile extends StatelessWidget {
  const _NotificationTile(this.n);

  final AppNotification n;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: n.unread ? const Color(0xFFFFFBEA) : Colors.white,
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: () {
            context.read<NotificationsBloc>().add(NotificationOpened(n.id));
            if (n.ticketId != null) context.push('/ticket/${n.ticketId}');
          },
          child: Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: n.unread ? const Color(0xFFFFD64D) : AppColors.line,
              ),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: AppColors.ink,
                    borderRadius: BorderRadius.circular(13),
                  ),
                  child: Center(
                    child: AppIcon(n.icon, size: 20, color: AppColors.brand),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _notificationText(
                          n.text,
                          context.watch<SettingsCubit>().state.language,
                        ),
                        style: AppText.body(
                          13.5,
                          weight: FontWeight.w700,
                          height: 1.3,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        whenLong(
                          n.createdAt,
                          english:
                              context.watch<SettingsCubit>().state.language ==
                              'en',
                        ),
                        style: AppText.body(12, color: AppColors.mute),
                      ),
                    ],
                  ),
                ),
                if (n.unread)
                  Container(
                    margin: const EdgeInsets.only(top: 6, left: 8),
                    width: 9,
                    height: 9,
                    decoration: const BoxDecoration(
                      color: AppColors.brand,
                      shape: BoxShape.circle,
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

// Ne traduire que les modèles générés par FixIt ; les titres et noms restent intacts.
String _notificationText(String text, String language) {
  if (language != 'en') return text;
  final patterns = <(RegExp, String Function(Match))>[
    (
      RegExp(r'^Nouvelle panne reçue : (FX-\d+) (.*)$'),
      (m) => 'New report received: ${m[1]} ${m[2]}',
    ),
    (
      RegExp(r'^Nouvelle intervention affectée : (FX-\d+) (.*)$'),
      (m) => 'New assignment: ${m[1]} ${m[2]}',
    ),
    (
      RegExp(r'^(FX-\d+) a été pris en charge$'),
      (m) => '${m[1]} has been assigned',
    ),
    (
      RegExp(r'^(FX-\d+) est en cours : l’intervention a commencé$'),
      (m) => '${m[1]} is in progress: work has started',
    ),
    (RegExp(r'^(FX-\d+) est clôturé$'), (m) => '${m[1]} is closed'),
    (
      RegExp(r'^Nouveau message sur (FX-\d+) : (.*)$'),
      (m) => 'New message on ${m[1]}: ${m[2]}',
    ),
    (
      RegExp(r'^Le responsable a répondu sur (FX-\d+)$'),
      (m) => 'The manager replied on ${m[1]}',
    ),
    (
      RegExp(r'^Blocage levé sur (FX-\d+)$'),
      (m) => 'Blocker cleared on ${m[1]}',
    ),
    (
      RegExp(r'^Blocage réglé sur (FX-\d+)$'),
      (m) => 'Blocker resolved on ${m[1]}',
    ),
    (
      RegExp(r'^(FX-\d+) a été clôturé par (.*)$'),
      (m) => '${m[1]} was closed by ${m[2]}',
    ),
    (
      RegExp(r'^(FX-\d+) : (.*) a commencé l’intervention$'),
      (m) => '${m[1]}: ${m[2]} started the intervention',
    ),
    (
      RegExp(r'^Message de (.*) sur le blocage (FX-\d+)$'),
      (m) => 'Message from ${m[1]} about the blocker on ${m[2]}',
    ),
  ];
  for (final (pattern, translate) in patterns) {
    final match = pattern.firstMatch(text);
    if (match != null) return translate(match);
  }
  return text;
}
