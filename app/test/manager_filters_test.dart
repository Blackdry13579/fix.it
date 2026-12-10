import 'package:fixit_app/features/tickets/domain/entities/ticket.dart';
import 'package:fixit_app/features/tickets/presentation/widgets/manager_list_controls.dart';
import 'package:flutter_test/flutter_test.dart';
import 'helpers/fixtures.dart';

void main() {
  test('combine les groupes et accepte plusieurs choix dans un groupe', () {
    final ticket = demoTicket(status: TicketStatus.fresh);
    const matching = ManagerFilters({
      'Catégorie': {'Électricité', 'Plomberie'},
      'Bâtiment': {'Bâtiment A'},
      'Statut': {'Nouveau'},
    });
    const wrong = ManagerFilters({
      'Catégorie': {'Plomberie'},
      'Bâtiment': {'Bâtiment A'},
    });
    expect(matching.matches(ticket), isTrue);
    expect(wrong.matches(ticket), isFalse);
  });
  test('filtre par date exacte de création', () {
    final ticket = demoTicket();
    const matching = ManagerFilters({
      'Date': {'2026-11-01'},
    });
    const wrong = ManagerFilters({
      'Date': {'2025-11-01'},
    });
    expect(matching.matches(ticket), isTrue);
    expect(wrong.matches(ticket), isFalse);
  });
}
