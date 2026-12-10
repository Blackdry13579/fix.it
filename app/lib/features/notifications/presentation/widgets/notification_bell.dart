import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/widgets/fx_button.dart';
import '../bloc/notifications_bloc.dart';

/// Cloche des en-têtes, avec un point jaune quand il y a du nouveau.
class NotificationBell extends StatelessWidget {
  const NotificationBell({super.key, this.lucide = false});
  final bool lucide;

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<NotificationsBloc, NotificationsState>(
      buildWhen: (a, b) => a.unreadCount != b.unreadCount,
      builder: (context, s) => lucide
          ? IconButton(
              tooltip: 'Notifications',
              onPressed: () => context.push('/notifications'),
              icon: Stack(
                clipBehavior: Clip.none,
                children: [
                  const Icon(LucideIcons.bell, size: 22),
                  if (s.unreadCount > 0)
                    Positioned(
                      right: -2,
                      top: -2,
                      child: Container(
                        width: 8,
                        height: 8,
                        decoration: const BoxDecoration(
                          color: Color(0xffFFC400),
                          shape: BoxShape.circle,
                        ),
                      ),
                    ),
                ],
              ),
            )
          : FxIconButton(
              icon: 'bell',
              tooltip: 'Notifications',
              bare: true,
              showDot: s.unreadCount > 0,
              onPressed: () => context.push('/notifications'),
            ),
    );
  }
}
