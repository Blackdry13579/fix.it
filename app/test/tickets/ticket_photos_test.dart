import 'package:fixit_app/features/tickets/data/models/ticket_model.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/fixtures.dart';

void main() {
  test('les photos du signalement survivent au passage par le cache', () {
    final data = TicketModel.toJson(demoTicket());
    data['photos'] = [
      'https://example.test/1.jpg',
      'https://example.test/2.jpg',
    ];
    final ticket = TicketModel.fromJson(data);
    expect(ticket.photos, data['photos']);
    expect(TicketModel.toJson(ticket)['photos'], data['photos']);
    expect(ticket.copyWith(duplicateCount: 2).photos, data['photos']);
  });
}
