import 'package:flutter/painting.dart';

const _months = [
  'janv.',
  'févr.',
  'mars',
  'avr.',
  'mai',
  'juin',
  'juil.',
  'août',
  'sept.',
  'oct.',
  'nov.',
  'déc.',
];

String _hm(DateTime d) =>
    '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';

bool _sameDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

/// « 09:41 », « Hier 09:41 » ou « 12 nov. » (listes et cartes).
String whenShort(DateTime date, {DateTime? now}) {
  final n = now ?? DateTime.now();
  final d = date.toLocal();
  if (_sameDay(d, n)) return _hm(d);
  if (_sameDay(d, n.subtract(const Duration(days: 1)))) return 'Hier ${_hm(d)}';
  return '${d.day} ${_months[d.month - 1]}';
}

/// « À l’instant », « Aujourd’hui, 09:41 », « Hier, 09:41 » ou « 12 nov., 09:41 » (messages, historique).
String whenLong(DateTime date, {DateTime? now, bool english = false}) {
  final n = now ?? DateTime.now();
  final d = date.toLocal();
  if (n.difference(d).inMinutes.abs() < 2) {
    return english ? 'Just now' : 'À l’instant';
  }
  if (_sameDay(d, n)) {
    return english ? 'Today, ${_hm(d)}' : 'Aujourd’hui, ${_hm(d)}';
  }
  if (_sameDay(d, n.subtract(const Duration(days: 1)))) {
    return english ? 'Yesterday, ${_hm(d)}' : 'Hier, ${_hm(d)}';
  }
  const englishMonths = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];
  return '${d.day} ${english ? englishMonths[d.month - 1] : _months[d.month - 1]}, ${_hm(d)}';
}

/// Initiales (2 lettres) sans « Dr. » ni « Prof. ».
String initialsOf(String name) {
  final clean = name.replaceAll(RegExp(r'(Dr\.|Prof\.)\s*'), '');
  return clean
      .split(' ')
      .where((w) => w.isNotEmpty)
      .map((w) => w[0])
      .take(2)
      .join();
}

/// Gris chaud stable pour un nom (même nom = même couleur).
Color avatarColorOf(String name) {
  var h = 0;
  for (final c in name.runes) {
    h = (h * 31 + c) % 360;
  }
  return HSLColor.fromAHSL(1, 45, 0.06, (20 + h % 22) / 100).toColor();
}

String firstName(String name) =>
    name.replaceAll(RegExp(r'(Dr\.|Prof\.)\s*'), '').split(' ').first;

String plural(int n, String one, String many) => n > 1 ? many : one;

final _emailRegex = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$');
bool isValidEmail(String v) => _emailRegex.hasMatch(v.trim());
