import 'package:fixit_app/features/auth/domain/entities/app_user.dart';
import 'package:fixit_app/features/tickets/domain/entities/ticket.dart';

const demoUser = AppUser(
  id: 'u1',
  name: 'Aminata Ouédraogo',
  email: 'aminata.ouedraogo@campus.bf',
  role: UserRole.reporter,
);

Ticket demoTicket({
  String id = 't1',
  String code = 'FX-1',
  TicketStatus status = TicketStatus.fresh,
  bool isBlocked = false,
  TechRef? technician,
}) => Ticket(
  id: id,
  code: code,
  title: 'Lampe grillée',
  description: 'Pas de lumière',
  categoryId: 'cat_elec',
  categoryName: 'Électricité',
  categoryIcon: 'bolt',
  categoryArt: 'electricity',
  otherCategory: '',
  placeId: 'p1',
  placeName: 'Bâtiment A',
  room: 'Salle 101',
  priority: Priority.medium,
  status: status,
  isPublic: true,
  isOwn: true,
  duplicateCount: 0,
  hasPosition: false,
  hasPhoto: false,
  createdAt: DateTime(2026, 11, 1),
  isBlocked: isBlocked,
  technician: technician,
);
