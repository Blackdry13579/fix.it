import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../notifications/presentation/bloc/notifications_bloc.dart';
import '../../technicians/presentation/bloc/technicians_bloc.dart';
import 'bloc/tickets_bloc.dart';

/// Après une action (affecter, clôturer...), on recharge ce que les autres écrans affichent :
/// la liste des pannes, les notifications et la charge des techniciens.
void refreshAfterAction(BuildContext context, {bool technicians = false}) {
  context.read<TicketsBloc>().add(const TicketsRequested());
  context.read<NotificationsBloc>().add(const NotificationsRequested());
  if (technicians) {
    context.read<TechniciansBloc>().add(const TechniciansRequested());
  }
}
