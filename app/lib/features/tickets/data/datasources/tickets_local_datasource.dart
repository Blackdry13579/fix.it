import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../../domain/entities/ticket.dart';
import '../models/ticket_model.dart';

/// Cache de la dernière liste affichée (F9 : cache puis réseau).
///
/// Les jetons ne passent jamais ici : `SharedPreferences` est un fichier en clair.
/// Ce cache ne contient que des données métier déjà visibles par l'utilisateur,
/// et il est vidé à la déconnexion et à l'expiration de la session.
class TicketsLocalDataSource {
  TicketsLocalDataSource(this._prefs);
  final SharedPreferences _prefs;
  Future<void> _tail = Future<void>.value();
  String? _activeScope;
  int _revision = 0;

  void startSession(String userId) {
    _revision++;
    _activeScope = userId;
  }

  Future<void> _enqueue(Future<void> Function() operation) {
    final result = _tail.then((_) => operation());
    _tail = result.then<void>((_) {}, onError: (Object _, StackTrace __) {});
    return result;
  }

  static const key = 'fixit.tickets.cache.v1';
  static const _prefix = 'fixit.tickets.cache.v2.';
  String _keyFor(String userId) => '$_prefix${Uri.encodeComponent(userId)}';

  List<Ticket> read(String userId) {
    if (userId != _activeScope) return const [];
    final raw = _prefs.getString(_keyFor(userId));
    if (raw == null || raw.isEmpty) return const [];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) return const [];
      return [
        for (final item in decoded)
          if (item is Map<String, dynamic>) TicketModel.fromJson(item),
      ];
    } catch (_) {
      // Une ancienne version du cache incompatible est simplement ignorée.
      return const [];
    }
  }

  Future<void> write(String userId, List<Ticket> tickets) {
    if (userId != _activeScope) return Future<void>.value();
    final revision = _revision;
    final serialized = jsonEncode([
      for (final t in tickets) TicketModel.toJson(t),
    ]);
    return _enqueue(() async {
      if (revision != _revision || userId != _activeScope) return;
      await _prefs.setString(_keyFor(userId), serialized);
    });
  }

  Future<void> clear() {
    _revision++;
    _activeScope = null;
    return _enqueue(() async {
      for (final name in _prefs.getKeys().where(
        (name) => name == key || name.startsWith(_prefix),
      )) {
        await _prefs.remove(name);
      }
    });
  }
}
