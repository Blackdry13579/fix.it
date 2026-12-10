import 'package:fixit_app/features/technicians/data/models/technician_model.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('le mot de passe renvoyé à la création est conservé pour affichage', () {
    final technician = TechnicianModel.fromJson({
      'id': 'technician-1',
      'name': 'Compte test',
      'email': 'technician@example.test',
      'role': 'technician',
      'temporaryPassword': 'unique-test-password',
    });
    expect(technician.temporaryPassword, 'unique-test-password');
    final ordinaryRead = TechnicianModel.fromJson({
      'id': 'technician-1',
      'name': 'Compte test',
      'email': 'technician@example.test',
      'role': 'technician',
    });
    expect(ordinaryRead.temporaryPassword, isNull);
  });
}
