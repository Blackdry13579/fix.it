import 'dart:math';

import '../../config/app_config.dart';
import 'mock_models.dart';
import 'mock_seed.dart';

/// Le faux serveur : applique les MÊMES règles que le vrai backend devra appliquer.
/// Il sert de référence au développeur backend (voir backend/README.md).
class MockStore {
  MockStore() {
    final seed = buildSeed();
    users = seed.users;
    places = seed.places;
    categories = seed.categories;
    tickets = seed.tickets;
    notifications = seed.notifications;
  }

  late List<MUser> users;
  late List<MPlace> places;
  late List<MCategory> categories;
  late List<MTicket> tickets;
  late List<MNotif> notifications;

  /// Jetons de rafraîchissement valides : refreshToken -> userId.
  final Map<String, String> _refreshTokens = {};
  final Map<String, bool> _notificationPreferences = {};
  int _seq = 0;
  final _random = Random();

  String _id(String prefix) =>
      '${prefix}_${DateTime.now().microsecondsSinceEpoch}_${_seq++}';

  // ---------------------------------------------------------------- entrée
  MockResponse handle({
    required String method,
    required String path,
    required Map<String, dynamic> query,
    required Map<String, dynamic> body,
    String? token,
  }) {
    final s = path.split('/').where((e) => e.isNotEmpty).toList();
    if (s.isEmpty) throw ApiError(404, 'NOT_FOUND', 'Route introuvable.');
    if (s[0] == 'auth') return _auth(method, s, body, token);

    final me = _requireUser(token);
    switch (s[0]) {
      case 'tickets':
        return _tickets(me, method, s, query, body);
      case 'notifications':
        return _notifications(me, method, s);
      case 'places':
        return _places(me, method, s, query, body);
      case 'categories':
        return _categories(me, method, s, body);
      case 'technicians':
        return _technicians(me, method, s, body);
      case 'users':
        return _users(me, method, s, query, body);
      case 'stats':
        return _stats(me, query);
    }
    throw ApiError(404, 'NOT_FOUND', 'Route introuvable.');
  }

  // ---------------------------------------------------------------- aides
  MUser _requireUser(String? token) {
    if (token == null || !token.startsWith('access.')) {
      throw ApiError(401, 'UNAUTHORIZED', 'Veuillez vous reconnecter.');
    }
    final id = token.substring('access.'.length);
    for (final u in users) {
      if (u.id == id) return u;
    }
    throw ApiError(401, 'UNAUTHORIZED', 'Veuillez vous reconnecter.');
  }

  void _only(MUser me, String role) {
    if (me.role != role) {
      throw ApiError(
        403,
        'FORBIDDEN',
        'Vous n’avez pas le droit de faire cela.',
      );
    }
  }

  MUser? _user(String? id) {
    for (final u in users) {
      if (u.id == id) return u;
    }
    return null;
  }

  MPlace? _place(String? id) {
    for (final p in places) {
      if (p.id == id) return p;
    }
    return null;
  }

  MCategory? _cat(String? id) {
    for (final c in categories) {
      if (c.id == id) return c;
    }
    return null;
  }

  MTicket _ticketOr404(String id) {
    for (final t in tickets) {
      if (t.id == id) return t;
    }
    throw ApiError(404, 'NOT_FOUND', 'Panne introuvable.');
  }

  int activeCount(String technicianId) => tickets
      .where(
        (t) =>
            t.technicianId == technicianId &&
            (t.status == 'assigned' || t.status == 'in_progress'),
      )
      .length;

  Never _invalid(Map<String, String> errors) =>
      throw ApiError(422, 'VALIDATION_ERROR', 'Données invalides.', {
        for (final e in errors.entries) e.key: [e.value],
      });

  static final _emailRe = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$');

  void _notify(String userId, String icon, String text, String? ticketId) {
    if (_notificationPreferences[userId] == false) return;
    notifications.insert(
      0,
      MNotif(
        id: _id('n'),
        userId: userId,
        icon: icon,
        text: text,
        at: DateTime.now(),
        ticketId: ticketId,
      ),
    );
  }

  void _notifyManagers(String icon, String text, String? ticketId) {
    for (final u in users.where((u) => u.role == 'manager')) {
      _notify(u.id, icon, text, ticketId);
    }
  }

  bool _canSee(MUser me, MTicket t) {
    switch (me.role) {
      case 'manager':
        return true;
      case 'technician':
        return t.technicianId == me.id;
      default:
        return t.reporterId == me.id || t.isPublic;
    }
  }

  /// Discussion réservée au demandeur propriétaire, au technicien affecté et au responsable.
  bool _canComment(MTicket t, MUser viewer) {
    if (viewer.role == 'manager') return true;
    if (t.reporterId == viewer.id) return true;
    return viewer.role == 'technician' && t.technicianId == viewer.id;
  }

  bool _isParticipantComment(MTicket t, MComment c) {
    if (c.authorRole == 'manager') return true;
    if (c.authorRole == 'reporter') return c.authorId == t.reporterId;
    return c.authorRole == 'technician' && t.technicianId == c.authorId;
  }

  MockResponse _ok(Object? data, [int status = 200]) =>
      MockResponse(status, {'data': data});

  // ---------------------------------------------------------------- DTO
  Map<String, dynamic> userDto(MUser u) => {
    'id': u.id,
    'name': u.name,
    'email': u.email,
    'role': u.role,
    'specialties': u.specialties,
    'since': u.since,
  };

  Map<String, dynamic> _commentDto(MComment c, MUser viewer) {
    final masked = viewer.role == 'reporter' && c.authorRole == 'technician';
    return {
      'id': c.id,
      'authorId': masked ? 'staff' : c.authorId,
      'authorName': masked ? 'Équipe technique' : c.authorName,
      'authorRole': c.authorRole,
      'text': c.text,
      'createdAt': c.at.toIso8601String(),
    };
  }

  Map<String, dynamic> ticketDto(MTicket t, MUser v, {bool detail = false}) {
    final cat = _cat(t.categoryId);
    final place = _place(t.placeId);
    final staff = v.role != 'reporter';
    final tech = _user(t.technicianId);
    final m = <String, dynamic>{
      'id': t.id,
      'code': t.code,
      'title': t.title,
      'description': t.description,
      'categoryId': cat?.id ?? 'cat_other',
      'categoryName': cat?.name ?? 'Autre',
      'categoryIcon': cat?.icon ?? 'info',
      'categoryArt': cat?.art ?? 'generic',
      'otherCategory': t.otherCategory,
      'placeId': t.placeId,
      'placeName': place?.name ?? 'Lieu supprimé',
      'room': t.room,
      'priority': t.priority,
      'status': t.status,
      'isPublic': t.isPublic,
      'isOwn': t.reporterId == v.id,
      'duplicateCount': t.duplicates,
      'hasPosition': t.lat != null,
      'latitude': t.lat,
      'longitude': t.lng,
      'hasPhoto': t.hasPhoto,
      'createdAt': t.createdAt.toIso8601String(),
    };
    if (staff) {
      m['reporterName'] = _user(t.reporterId)?.name ?? '';
      m['isBlocked'] = t.block != null;
      m['technician'] = tech == null
          ? null
          : {
              'id': tech.id,
              'name': tech.name,
              'specialties': tech.specialties,
              'activeCount': activeCount(tech.id),
            };
    }
    if (detail) {
      m['comments'] = [
        for (final c in t.comments.where((c) => _isParticipantComment(t, c)))
          _commentDto(c, v),
      ];
      if (staff) {
        m['log'] = [
          for (final l in t.log)
            {
              'kind': l.kind,
              'text': l.text,
              'who': l.who,
              'createdAt': l.at.toIso8601String(),
            },
        ];
        final b = t.block;
        m['block'] = b == null
            ? null
            : {
                'reason': b.reason,
                'note': b.note,
                'thread': [
                  for (final c in b.thread.where(
                    (c) => _isParticipantComment(t, c),
                  ))
                    _commentDto(c, v),
                ],
              };
      }
    }
    return m;
  }

  Map<String, dynamic> _placeDto(MPlace p) => {
    'id': p.id,
    'name': p.name,
    'kind': p.kind,
    'rooms': [
      for (final r in p.rooms) {'id': r.id, 'name': r.name, 'kind': r.kind},
    ],
  };

  Map<String, dynamic> _catDto(MCategory c) => {
    'id': c.id,
    'name': c.name,
    'icon': c.icon,
    'art': c.art,
    'isOther': c.isOther,
  };

  Map<String, dynamic> _techDto(MUser u) {
    final n = activeCount(u.id);
    return {
      ...userDto(u),
      'activeCount': n,
      'maxActive': AppConfig.maxActiveTickets,
      'isAvailable': n < AppConfig.maxActiveTickets,
      'closedCount': tickets
          .where((t) => t.technicianId == u.id && t.status == 'closed')
          .length,
    };
  }

  // ---------------------------------------------------------------- auth
  Map<String, dynamic> _session(MUser u) {
    final refresh = 'refresh.${u.id}.${_seq++}';
    _refreshTokens[refresh] = u.id;
    return {
      'user': userDto(u),
      'accessToken': 'access.${u.id}',
      'refreshToken': refresh,
    };
  }

  MockResponse _auth(
    String method,
    List<String> s,
    Map<String, dynamic> body,
    String? token,
  ) {
    final action = s.length > 1 ? s[1] : '';
    if (method == 'POST' && action == 'register') {
      final name = '${body['name'] ?? ''}'.trim();
      final email = '${body['email'] ?? ''}'.trim().toLowerCase();
      final password = '${body['password'] ?? ''}';
      final errors = <String, String>{};
      if (name.length < 3) errors['name'] = 'Entrez votre nom complet.';
      if (!_emailRe.hasMatch(email)) {
        errors['email'] = 'Entrez une adresse e-mail valide.';
      }
      if (password.length < 8) errors['password'] = '8 caractères au minimum.';
      if (errors.isNotEmpty) _invalid(errors);
      if (users.any((u) => u.email == email)) {
        throw ApiError(409, 'EMAIL_TAKEN', 'Cet e-mail a déjà un compte.');
      }
      // Le rôle n'est JAMAIS choisi par le client : toute inscription crée un demandeur.
      final u = MUser(
        id: _id('u'),
        name: name,
        email: email,
        password: password,
        role: 'reporter',
      );
      users.add(u);
      return _ok(_session(u), 201);
    }
    if (method == 'POST' && action == 'login') {
      final email = '${body['email'] ?? ''}'.trim().toLowerCase();
      final password = '${body['password'] ?? ''}';
      for (final u in users) {
        if (u.email == email && u.password == password) return _ok(_session(u));
      }
      throw ApiError(
        401,
        'INVALID_CREDENTIALS',
        'E-mail ou mot de passe incorrect.',
      );
    }
    if (method == 'POST' && action == 'refresh') {
      final old = '${body['refreshToken'] ?? ''}';
      final uid = _refreshTokens.remove(
        old,
      ); // rotation : un jeton ne sert qu'une fois
      final u = _user(uid);
      if (u == null) {
        throw ApiError(401, 'UNAUTHORIZED', 'Veuillez vous reconnecter.');
      }
      final session = _session(u);
      return _ok({
        'accessToken': session['accessToken'],
        'refreshToken': session['refreshToken'],
      });
    }
    if (method == 'POST' && action == 'logout') {
      _refreshTokens.remove('${body['refreshToken'] ?? ''}');
      return const MockResponse(204);
    }
    if (method == 'GET' && action == 'me') {
      return _ok(userDto(_requireUser(token)));
    }
    throw ApiError(404, 'NOT_FOUND', 'Route introuvable.');
  }

  // ---------------------------------------------------------------- tickets
  MockResponse _tickets(
    MUser me,
    String method,
    List<String> s,
    Map<String, dynamic> q,
    Map<String, dynamic> b,
  ) {
    if (method == 'GET' && s.length == 1) {
      final scope = '${q['scope'] ?? ''}';
      final status = '${q['status'] ?? ''}';
      final category = '${q['categoryId'] ?? ''}';
      final search = '${q['q'] ?? ''}'.toLowerCase();
      var list = tickets.where((t) => _canSee(me, t));
      if (me.role == 'reporter') {
        if (scope == 'mine') list = list.where((t) => t.reporterId == me.id);
        if (scope == 'campus') list = list.where((t) => t.reporterId != me.id);
      }
      if (status.isNotEmpty) list = list.where((t) => t.status == status);
      if (category.isNotEmpty) {
        list = list.where((t) => t.categoryId == category);
      }
      if (search.isNotEmpty) {
        list = list.where(
          (t) =>
              '${t.title} ${_place(t.placeId)?.name ?? ''} ${t.room} ${t.code} ${_cat(t.categoryId)?.name ?? ''} ${t.otherCategory}'
                  .toLowerCase()
                  .contains(search),
        );
      }
      final out = list.toList()..sort((a, b) => b.number.compareTo(a.number));
      return _ok([for (final t in out) ticketDto(t, me)]);
    }
    if (method == 'GET' && s.length == 2 && s[1] == 'duplicates') {
      final cat = '${q['categoryId'] ?? ''}';
      final place = '${q['placeId'] ?? ''}';
      final out = tickets.where(
        (t) =>
            t.categoryId == cat &&
            t.placeId == place &&
            t.status != 'closed' &&
            t.isPublic,
      );
      return _ok([for (final t in out) ticketDto(t, me)]);
    }
    if (method == 'POST' && s.length == 1) return _createTicket(me, b);

    if (s.length >= 2) {
      final t = _ticketOr404(s[1]);
      if (!_canSee(me, t)) {
        throw ApiError(404, 'NOT_FOUND', 'Panne introuvable.');
      }
      if (method == 'GET' && s.length == 2) {
        return _ok(ticketDto(t, me, detail: true));
      }
      if (method == 'POST' && s.length == 3) {
        switch (s[2]) {
          case 'plusone':
            return _plusOne(me, t);
          case 'assign':
            return _assign(me, t, b);
          case 'start':
            return _start(me, t);
          case 'close':
            return _close(me, t, b);
          case 'block':
            return _block(me, t, b);
          case 'unblock':
            return _unblock(me, t);
          case 'comments':
            return _comment(me, t, b);
        }
      }
      if (method == 'POST' &&
          s.length == 4 &&
          s[2] == 'block' &&
          s[3] == 'messages') {
        return _blockMessage(me, t, b);
      }
    }
    throw ApiError(404, 'NOT_FOUND', 'Route introuvable.');
  }

  MockResponse _createTicket(MUser me, Map<String, dynamic> b) {
    _only(me, 'reporter');
    final title = '${b['title'] ?? ''}'.trim();
    final catId = '${b['categoryId'] ?? ''}';
    final cat = _cat(catId);
    final placeId = '${b['placeId'] ?? ''}';
    final other = '${b['otherCategory'] ?? ''}'.trim();
    final errors = <String, String>{};
    if (title.isEmpty) errors['title'] = 'Ajoutez un titre court.';
    if (cat == null) errors['categoryId'] = 'Choisissez le type de panne.';
    if (cat != null && cat.isOther && other.isEmpty) {
      errors['otherCategory'] = 'Indiquez quelle est la panne.';
    }
    if (_place(placeId) == null) errors['placeId'] = 'Choisissez le lieu.';
    if (b['hasPhoto'] != true) {
      errors['photo'] = 'Ajoutez une photo de la panne.';
    }
    if (errors.isNotEmpty) _invalid(errors);
    final number = tickets.map((t) => t.number).reduce(max) + 1;
    final t = MTicket(
      id: 't$number',
      number: number,
      title: title,
      description: '${b['description'] ?? ''}'.trim().isEmpty
          ? 'Pas d’explication.'
          : '${b['description']}'.trim(),
      categoryId: catId,
      otherCategory: cat!.isOther ? other : '',
      placeId: placeId,
      room: '${b['room'] ?? ''}',
      priority: 'medium',
      status: 'new',
      reporterId: me.id,
      createdAt: DateTime.now(),
      isPublic: b['isPublic'] != false,
      lat: (b['latitude'] as num?)?.toDouble(),
      lng: (b['longitude'] as num?)?.toDouble(),
    );
    t.log.add(
      MLog(
        kind: 'new',
        text: 'Signalement envoyé',
        who: me.name,
        at: t.createdAt,
      ),
    );
    tickets.insert(0, t);
    _notifyManagers(
      'list',
      'Nouvelle panne reçue : ${t.code} ${t.title}',
      t.id,
    );
    return _ok(ticketDto(t, me, detail: true), 201);
  }

  MockResponse _plusOne(MUser me, MTicket t) {
    _only(me, 'reporter');
    if (t.status == 'closed') {
      throw ApiError(409, 'CONFLICT', 'Cette panne est déjà clôturée.');
    }
    t.duplicates++;
    return _ok(ticketDto(t, me, detail: true));
  }

  MockResponse _assign(MUser me, MTicket t, Map<String, dynamic> b) {
    _only(me, 'manager');
    if (t.status == 'closed') {
      throw ApiError(409, 'CONFLICT', 'Cette panne est déjà clôturée.');
    }
    final tech = _user('${b['technicianId'] ?? ''}');
    if (tech == null || tech.role != 'technician') {
      throw ApiError(404, 'NOT_FOUND', 'Technicien introuvable.');
    }
    if (t.technicianId != tech.id &&
        activeCount(tech.id) >= AppConfig.maxActiveTickets) {
      throw ApiError(
        409,
        'TECHNICIAN_BUSY',
        '${tech.name} a déjà ${AppConfig.maxActiveTickets} interventions actives.',
      );
    }
    final first = t.technicianId == null;
    t.technicianId = tech.id;
    if (t.status == 'new') t.status = 'assigned';
    t.log.add(
      MLog(
        kind: 'assigned',
        text: '${first ? 'Affecté' : 'Réaffecté'} à ${tech.name}',
        who: me.name,
        at: DateTime.now(),
      ),
    );
    _notify(
      tech.id,
      'alert',
      'Nouvelle intervention affectée : ${t.code} ${t.title}',
      t.id,
    );
    _notify(t.reporterId, 'users', '${t.code} a été pris en charge', t.id);
    return _ok(ticketDto(t, me, detail: true));
  }

  void _requireAssignedTech(MUser me, MTicket t) {
    _only(me, 'technician');
    if (t.technicianId != me.id) {
      throw ApiError(403, 'FORBIDDEN', 'Cette panne ne vous est pas affectée.');
    }
  }

  MockResponse _start(MUser me, MTicket t) {
    _requireAssignedTech(me, t);
    if (t.status != 'assigned') {
      throw ApiError(
        409,
        'INVALID_TRANSITION',
        'Cette panne ne peut pas démarrer.',
      );
    }
    t.status = 'in_progress';
    t.log.add(
      MLog(
        kind: 'in_progress',
        text: 'Intervention démarrée',
        who: me.name,
        at: DateTime.now(),
      ),
    );
    _notify(
      t.reporterId,
      'wrench',
      '${t.code} est en cours : l’intervention a commencé',
      t.id,
    );
    _notifyManagers(
      'wrench',
      '${t.code} : ${me.name} a commencé l’intervention',
      t.id,
    );
    return _ok(ticketDto(t, me, detail: true));
  }

  MockResponse _close(MUser me, MTicket t, Map<String, dynamic> b) {
    _requireAssignedTech(me, t);
    if (t.status != 'in_progress') {
      throw ApiError(
        409,
        'INVALID_TRANSITION',
        'Cette panne n’est pas en cours.',
      );
    }
    final note = '${b['note'] ?? ''}'.trim();
    if (note.isEmpty) _invalid({'note': 'Indiquez ce que vous avez fait.'});
    t.status = 'closed';
    t.closedAt = DateTime.now();
    t.block = null;
    t.log.add(
      MLog(
        kind: 'closed',
        text: 'Intervention clôturée : $note',
        who: me.name,
        at: t.closedAt!,
      ),
    );
    _notify(t.reporterId, 'check', '${t.code} est clôturé', t.id);
    _notifyManagers('check', '${t.code} a été clôturé par ${me.name}', t.id);
    return _ok(ticketDto(t, me, detail: true));
  }

  static const blockReasons = {
    'missing_material': 'Matériel manquant',
    'access': 'Accès',
    'skill': 'Compétence',
    'missing_info': 'Informations manquantes',
    'safety': 'Sécurité',
    'external': 'Externe',
  };

  MockResponse _block(MUser me, MTicket t, Map<String, dynamic> b) {
    _requireAssignedTech(me, t);
    if (t.status != 'in_progress') {
      throw ApiError(
        409,
        'INVALID_TRANSITION',
        'Cette panne n’est pas en cours.',
      );
    }
    if (t.block != null) {
      throw ApiError(409, 'CONFLICT', 'Un blocage est déjà signalé.');
    }
    final reason = '${b['reason'] ?? ''}';
    final note = '${b['note'] ?? ''}'.trim();
    final errors = <String, String>{};
    if (!blockReasons.containsKey(reason)) {
      errors['reason'] = 'Choisissez une raison.';
    }
    if (note.isEmpty) errors['note'] = 'Ajoutez une explication.';
    if (errors.isNotEmpty) _invalid(errors);
    final first = MComment(
      id: _id('c'),
      authorId: me.id,
      authorName: me.name,
      authorRole: 'technician',
      text: note,
      at: DateTime.now(),
    );
    t.block = MBlock(reason: reason, note: note, thread: [first]);
    t.log.add(
      MLog(
        kind: 'blocked',
        text: 'Blocage signalé : ${blockReasons[reason]}',
        who: me.name,
        at: DateTime.now(),
      ),
    );
    _notifyManagers(
      'alert',
      'Blocage sur ${t.code} : ${blockReasons[reason]} (${me.name})',
      t.id,
    );
    return _ok(ticketDto(t, me, detail: true));
  }

  MockResponse _unblock(MUser me, MTicket t) {
    final isTech = me.role == 'technician' && t.technicianId == me.id;
    if (me.role != 'manager' && !isTech) {
      throw ApiError(
        403,
        'FORBIDDEN',
        'Vous n’avez pas le droit de faire cela.',
      );
    }
    if (t.block == null) {
      throw ApiError(409, 'CONFLICT', 'Aucun blocage à lever.');
    }
    t.block = null;
    t.log.add(
      MLog(
        kind: 'unblocked',
        text: 'Blocage levé',
        who: me.name,
        at: DateTime.now(),
      ),
    );
    if (me.role == 'manager' && t.technicianId != null) {
      _notify(t.technicianId!, 'check', 'Blocage levé sur ${t.code}', t.id);
    } else {
      _notifyManagers('check', 'Blocage réglé sur ${t.code}', t.id);
    }
    return _ok(ticketDto(t, me, detail: true));
  }

  MockResponse _comment(MUser me, MTicket t, Map<String, dynamic> b) {
    if (!_canComment(t, me)) {
      throw ApiError(
        403,
        'FORBIDDEN',
        'Vous n’avez pas le droit de faire cela.',
      );
    }
    final text = '${b['text'] ?? ''}'.trim();
    if (text.isEmpty) _invalid({'text': 'Écrivez un message.'});
    t.comments.add(
      MComment(
        id: _id('c'),
        authorId: me.id,
        authorName: me.name,
        authorRole: me.role,
        text: text,
        at: DateTime.now(),
      ),
    );
    final msg = 'Nouveau message sur ${t.code} : ${t.title}';
    if (me.role != 'manager') _notifyManagers('msg', msg, t.id);
    if (t.technicianId != null && t.technicianId != me.id) {
      _notify(t.technicianId!, 'msg', msg, t.id);
    }
    if (t.reporterId != me.id) _notify(t.reporterId, 'msg', msg, t.id);
    return _ok(ticketDto(t, me, detail: true), 201);
  }

  MockResponse _blockMessage(MUser me, MTicket t, Map<String, dynamic> b) {
    if (!_canComment(t, me)) {
      throw ApiError(
        403,
        'FORBIDDEN',
        'Vous n’avez pas le droit de faire cela.',
      );
    }
    final blk = t.block;
    if (blk == null) throw ApiError(409, 'CONFLICT', 'Aucun blocage en cours.');
    final text = '${b['text'] ?? ''}'.trim();
    if (text.isEmpty) _invalid({'text': 'Écrivez un message.'});
    blk.thread.add(
      MComment(
        id: _id('c'),
        authorId: me.id,
        authorName: me.name,
        authorRole: me.role,
        text: text,
        at: DateTime.now(),
      ),
    );
    if (me.role == 'manager' && t.technicianId != null) {
      _notify(
        t.technicianId!,
        'msg',
        'Le responsable a répondu sur ${t.code}',
        t.id,
      );
    } else {
      _notifyManagers(
        'msg',
        'Message de ${me.name} sur le blocage ${t.code}',
        t.id,
      );
    }
    return _ok(ticketDto(t, me, detail: true), 201);
  }

  // ---------------------------------------------------------------- notifications
  MockResponse _notifications(MUser me, String method, List<String> s) {
    final mine = notifications.where((n) => n.userId == me.id).toList();
    Map<String, dynamic> dto(MNotif n) => {
      'id': n.id,
      'icon': n.icon,
      'text': n.text,
      'createdAt': n.at.toIso8601String(),
      'unread': n.unread,
      'ticketId': n.ticketId,
    };
    if (method == 'GET' && s.length == 1) {
      return _ok([for (final n in mine) dto(n)]);
    }
    if (method == 'POST' && s.length == 2 && s[1] == 'read-all') {
      for (final n in mine) {
        n.unread = false;
      }
      return const MockResponse(204);
    }
    if (method == 'POST' && s.length == 3 && s[2] == 'read') {
      for (final n in mine) {
        if (n.id == s[1]) n.unread = false;
      }
      return const MockResponse(204);
    }
    throw ApiError(404, 'NOT_FOUND', 'Route introuvable.');
  }

  // ---------------------------------------------------------------- lieux
  MockResponse _places(
    MUser me,
    String method,
    List<String> s,
    Map<String, dynamic> q,
    Map<String, dynamic> b,
  ) {
    if (method == 'GET' && s.length == 1) {
      return _ok([for (final p in places) _placeDto(p)]);
    }
    if (method == 'GET' && s.length == 2 && s[1] == 'nearest') {
      // Le vrai backend compare les coordonnées reçues à celles des lieux.
      // Ici on choisit un lieu au hasard pour la démonstration.
      if (places.isEmpty) {
        throw ApiError(404, 'NOT_FOUND', 'Aucun lieu enregistré.');
      }
      return _ok(_placeDto(places[_random.nextInt(places.length)]));
    }
    _only(me, 'manager');
    if (method == 'POST' && s.length == 1) {
      final name = '${b['name'] ?? ''}'.trim();
      if (name.isEmpty) _invalid({'name': 'Entrez le nom du lieu.'});
      if (places.any((p) => p.name.toLowerCase() == name.toLowerCase())) {
        throw ApiError(409, 'CONFLICT', 'Ce lieu existe déjà.');
      }
      final p = MPlace(
        id: _id('p'),
        name: name,
        kind: '${b['kind'] ?? 'Bâtiment'}',
      );
      places.add(p);
      return _ok(_placeDto(p), 201);
    }
    final p = _place(s.length > 1 ? s[1] : null);
    if (p == null) throw ApiError(404, 'NOT_FOUND', 'Lieu introuvable.');
    if (method == 'PATCH' && s.length == 2) {
      final name = '${b['name'] ?? p.name}'.trim();
      if (name.isEmpty) _invalid({'name': 'Entrez le nom du lieu.'});
      if (places.any(
        (o) => o.id != p.id && o.name.toLowerCase() == name.toLowerCase(),
      )) {
        throw ApiError(409, 'CONFLICT', 'Ce lieu existe déjà.');
      }
      p.name = name;
      p.kind = '${b['kind'] ?? p.kind}';
      return _ok(_placeDto(p));
    }
    if (method == 'DELETE' && s.length == 2) {
      places.remove(p);
      return const MockResponse(204);
    }
    if (method == 'POST' && s.length == 3 && s[2] == 'rooms') {
      final name = '${b['name'] ?? ''}'.trim();
      if (name.isEmpty) _invalid({'name': 'Entrez le nom de la salle.'});
      p.rooms.add(
        MRoom(
          id: _id('r'),
          name: name,
          kind: '${b['kind'] ?? 'Salle de cours'}',
        ),
      );
      return _ok(_placeDto(p), 201);
    }
    if (s.length == 4 && s[2] == 'rooms') {
      MRoom? room;
      for (final r in p.rooms) {
        if (r.id == s[3]) room = r;
      }
      if (room == null) throw ApiError(404, 'NOT_FOUND', 'Salle introuvable.');
      if (method == 'PATCH') {
        final name = '${b['name'] ?? room.name}'.trim();
        if (name.isEmpty) _invalid({'name': 'Entrez le nom de la salle.'});
        for (final t in tickets) {
          if (t.placeId == p.id && t.room == room.name) t.room = name;
        }
        room.name = name;
        room.kind = '${b['kind'] ?? room.kind}';
        return _ok(_placeDto(p));
      }
      if (method == 'DELETE') {
        p.rooms.remove(room);
        return const MockResponse(204);
      }
    }
    throw ApiError(404, 'NOT_FOUND', 'Route introuvable.');
  }

  // ---------------------------------------------------------------- catégories
  MockResponse _categories(
    MUser me,
    String method,
    List<String> s,
    Map<String, dynamic> b,
  ) {
    if (method == 'GET' && s.length == 1) {
      return _ok([for (final c in categories) _catDto(c)]);
    }
    _only(me, 'manager');
    if (method == 'POST' && s.length == 1) {
      final name = '${b['name'] ?? ''}'.trim();
      if (name.isEmpty) _invalid({'name': 'Entrez le nom de la catégorie.'});
      if (categories.any((c) => c.name.toLowerCase() == name.toLowerCase())) {
        throw ApiError(409, 'CONFLICT', 'Cette catégorie existe déjà.');
      }
      final c = MCategory(
        id: _id('cat'),
        name: name,
        icon: '${b['icon'] ?? 'wrench'}',
      );
      // « Autre » reste toujours la dernière.
      final otherIndex = categories.indexWhere((e) => e.isOther);
      categories.insert(otherIndex < 0 ? categories.length : otherIndex, c);
      return _ok(_catDto(c), 201);
    }
    final c = _cat(s.length > 1 ? s[1] : null);
    if (c == null) throw ApiError(404, 'NOT_FOUND', 'Catégorie introuvable.');
    if (c.isOther) {
      throw ApiError(409, 'CONFLICT', '« Autre » ne peut pas être modifiée.');
    }
    if (method == 'PATCH' && s.length == 2) {
      final name = '${b['name'] ?? c.name}'.trim();
      if (name.isEmpty) _invalid({'name': 'Entrez le nom de la catégorie.'});
      if (categories.any(
        (o) => o.id != c.id && o.name.toLowerCase() == name.toLowerCase(),
      )) {
        throw ApiError(409, 'CONFLICT', 'Cette catégorie existe déjà.');
      }
      c.name = name;
      c.icon = '${b['icon'] ?? c.icon}';
      return _ok(_catDto(c));
    }
    if (method == 'DELETE' && s.length == 2) {
      categories.remove(c);
      return const MockResponse(204);
    }
    throw ApiError(404, 'NOT_FOUND', 'Route introuvable.');
  }

  // ---------------------------------------------------------------- techniciens
  MockResponse _technicians(
    MUser me,
    String method,
    List<String> s,
    Map<String, dynamic> b,
  ) {
    _only(me, 'manager');
    if (method == 'GET' && s.length == 1) {
      return _ok([
        for (final u in users.where((u) => u.role == 'technician')) _techDto(u),
      ]);
    }
    if (method == 'GET' && s.length == 2) {
      final u = _user(s[1]);
      if (u == null || u.role != 'technician') {
        throw ApiError(404, 'NOT_FOUND', 'Technicien introuvable.');
      }
      final mine = tickets.where((t) => t.technicianId == u.id).toList()
        ..sort((a, b) => b.number.compareTo(a.number));
      return _ok({
        ..._techDto(u),
        'current': [
          for (final t in mine.where((t) => t.status != 'closed'))
            ticketDto(t, me),
        ],
        'done': [
          for (final t in mine.where((t) => t.status == 'closed'))
            ticketDto(t, me),
        ],
      });
    }
    if (method == 'POST' && s.length == 1) {
      final name = '${b['name'] ?? ''}'.trim();
      final email = '${b['email'] ?? ''}'.trim().toLowerCase();
      final specs = [
        for (final e in (b['specialties'] as List? ?? const [])) '$e',
      ];
      final errors = <String, String>{};
      if (name.length < 3) errors['name'] = 'Entrez le nom complet.';
      if (!_emailRe.hasMatch(email)) {
        errors['email'] = 'Entrez une adresse e-mail valide.';
      }
      if (specs.isEmpty) {
        errors['specialties'] = 'Choisissez au moins une spécialité.';
      }
      if (errors.isNotEmpty) _invalid(errors);
      if (users.any((u) => u.email == email)) {
        throw ApiError(409, 'EMAIL_TAKEN', 'Cet e-mail a déjà un compte.');
      }
      const tempPassword = 'FixIt-2026';
      final u = MUser(
        id: _id('u'),
        name: name,
        email: email,
        password: tempPassword,
        role: 'technician',
        specialties: specs,
        since: 'nov. 2026',
      );
      users.add(u);
      return _ok({..._techDto(u), 'temporaryPassword': tempPassword}, 201);
    }
    throw ApiError(404, 'NOT_FOUND', 'Route introuvable.');
  }

  // ---------------------------------------------------------------- utilisateurs
  MockResponse _users(
    MUser me,
    String method,
    List<String> s,
    Map<String, dynamic> q,
    Map<String, dynamic> b,
  ) {
    if (s.length == 3 && s[1] == 'me' && s[2] == 'notifications') {
      if (method == 'GET') {
        return _ok({'enabled': _notificationPreferences[me.id] ?? true});
      }
      if (method == 'PATCH') {
        if (b['enabled'] is! bool) _invalid({'enabled': 'Valeur invalide.'});
        _notificationPreferences[me.id] = b['enabled'] as bool;
        return _ok({'enabled': b['enabled']});
      }
    }
    if (method == 'PATCH' && s.length == 2 && s[1] == 'me') {
      // Un technicien ne modifie pas ses propres informations.
      if (me.role == 'technician') {
        throw ApiError(
          403,
          'FORBIDDEN',
          'Vous n’avez pas le droit de faire cela.',
        );
      }
      final name = '${b['name'] ?? me.name}'.trim();
      final email = '${b['email'] ?? me.email}'.trim().toLowerCase();
      final errors = <String, String>{};
      if (name.length < 3) errors['name'] = 'Entrez votre nom complet.';
      if (!_emailRe.hasMatch(email)) {
        errors['email'] = 'Entrez une adresse e-mail valide.';
      }
      if (errors.isNotEmpty) _invalid(errors);
      if (users.any((u) => u.id != me.id && u.email == email)) {
        throw ApiError(409, 'EMAIL_TAKEN', 'Cet e-mail a déjà un compte.');
      }
      me.name = name;
      me.email = email;
      return _ok(userDto(me));
    }
    if (me.role != 'manager' && me.role != 'admin') _only(me, 'manager');
    if (method == 'GET' && s.length == 1) {
      return _ok([
        for (final u in users.where(
          (u) =>
              u.role != 'admin' && (me.role == 'admin' || u.role != 'manager'),
        ))
          _techDto(u),
      ]);
    }
    if (method == 'POST' && s.length == 3 && s[2] == 'role') {
      _only(me, 'admin');
      final u = _user(s[1]);
      if (u == null || u.role == 'admin') {
        throw ApiError(404, 'NOT_FOUND', 'Utilisateur introuvable.');
      }
      final role = '${b['role'] ?? ''}';
      if (role != 'technician' && role != 'reporter' && role != 'manager') {
        _invalid({'role': 'Rôle invalide.'});
      }
      if (role == 'technician' && u.role != 'technician') {
        throw ApiError(
          409,
          'CONFLICT',
          'Un technicien doit avoir un compte créé par un responsable ou un administrateur.',
        );
      }
      if (role == 'reporter' && activeCount(u.id) > 0) {
        throw ApiError(
          409,
          'TECHNICIAN_BUSY',
          '${u.name} a encore ${activeCount(u.id)} intervention(s) active(s). Réaffectez-les d’abord.',
        );
      }
      u.role = role;
      if (role == 'technician') {
        u.specialties = ['Général'];
        u.since = 'nov. 2026';
      }
      return _ok(_techDto(u));
    }
    throw ApiError(404, 'NOT_FOUND', 'Route introuvable.');
  }

  // ---------------------------------------------------------------- statistiques
  MockResponse _stats(MUser me, Map<String, dynamic> q) {
    _only(me, 'manager');
    final days = int.tryParse('${q['days'] ?? 7}') ?? 7;
    final since = q['all'] == 'true'
        ? null
        : q['from'] != null
        ? DateTime.parse('${q['from']}')
        : DateTime.now().subtract(Duration(days: days));
    final until = q['to'] == null ? null : DateTime.parse('${q['to']}');
    final inPeriod = tickets
        .where(
          (t) =>
              (since == null || !t.createdAt.isBefore(since)) &&
              (until == null || t.createdAt.isBefore(until)),
        )
        .toList();
    final byPlace = <String, int>{};
    for (final p in places) {
      byPlace[p.name] = inPeriod.where((t) => t.placeId == p.id).length;
    }
    final byCat = <String, int>{};
    for (final c in categories) {
      final n = inPeriod.where((t) => t.categoryId == c.id).length;
      if (n > 0) byCat[c.name] = n;
    }
    final closed = inPeriod
        .where((t) => t.status == 'closed' && t.closedAt != null)
        .toList();
    final rate = inPeriod.isEmpty
        ? 0
        : (closed.length * 100 / inPeriod.length).round();
    final hours = closed.isEmpty
        ? 0.0
        : closed
                  .map(
                    (t) => t.closedAt!.difference(t.createdAt).inMinutes / 60,
                  )
                  .reduce((a, b) => a + b) /
              closed.length;
    return _ok({
      'days': days,
      'total': inPeriod.length,
      'resolutionRate': rate,
      'averageResolutionHours': double.parse(hours.toStringAsFixed(1)),
      'byPlace': byPlace,
      'byCategory': byCat,
      if (q['all'] == 'true' || q['from'] != null) ...{
        'statusCounts': {
          'fresh': inPeriod.where((t) => t.status == 'new').length,
          'active': inPeriod
              .where((t) => t.status == 'assigned' || t.status == 'in_progress')
              .length,
          'closed': inPeriod.where((t) => t.status == 'closed').length,
          'blocked': inPeriod
              .where((t) => t.block != null && t.status != 'closed')
              .length,
        },
        'team': [
          for (final user in users.where(
            (u) =>
                u.role == 'technician' &&
                inPeriod.any((t) => t.technicianId == u.id),
          ))
            {
              'id': user.id,
              'name': user.name,
              'active': inPeriod
                  .where(
                    (t) =>
                        t.technicianId == user.id &&
                        (t.status == 'assigned' || t.status == 'in_progress'),
                  )
                  .length,
              'closed': inPeriod
                  .where(
                    (t) => t.technicianId == user.id && t.status == 'closed',
                  )
                  .length,
            },
        ],
      },
    });
  }
}
