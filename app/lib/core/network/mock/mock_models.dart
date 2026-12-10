// Objets internes du faux serveur (ils ressemblent aux documents MongoDB du vrai backend).

class MUser {
  MUser({
    required this.id,
    required this.name,
    required this.email,
    required this.password,
    required this.role,
    this.specialties = const [],
    this.since = '',
  });

  String id;
  String name;
  String email;
  String password;

  /// reporter | technician | manager
  String role;
  List<String> specialties;
  String since;
}

class MRoom {
  MRoom({required this.id, required this.name, required this.kind});

  String id;
  String name;
  String kind;
}

class MPlace {
  MPlace({
    required this.id,
    required this.name,
    required this.kind,
    List<MRoom>? rooms,
  }) : rooms = rooms ?? [];

  String id;
  String name;
  String kind;
  List<MRoom> rooms;
}

class MCategory {
  MCategory({
    required this.id,
    required this.name,
    required this.icon,
    this.art = 'generic',
    this.isOther = false,
  });

  String id;
  String name;
  String icon;

  /// Illustration : electricity | water | equipment | aircon | doors | internet | generic
  String art;
  bool isOther;
}

class MComment {
  MComment({
    required this.id,
    required this.authorId,
    required this.authorName,
    required this.authorRole,
    required this.text,
    required this.at,
  });

  String id;
  String authorId;
  String authorName;
  String authorRole;
  String text;
  DateTime at;
}

class MLog {
  MLog({
    required this.kind,
    required this.text,
    required this.who,
    required this.at,
  });

  /// new | assigned | in_progress | closed | blocked | unblocked
  String kind;
  String text;
  String who;
  DateTime at;
}

class MBlock {
  MBlock({required this.reason, required this.note, List<MComment>? thread})
    : thread = thread ?? [];

  /// missing_material | access | skill | missing_info | safety | external
  String reason;
  String note;
  List<MComment> thread;
}

class MTicket {
  MTicket({
    required this.id,
    required this.number,
    required this.title,
    required this.description,
    required this.categoryId,
    required this.placeId,
    required this.room,
    required this.priority,
    required this.status,
    required this.reporterId,
    required this.createdAt,
    this.otherCategory = '',
    this.technicianId,
    this.isPublic = true,
    this.duplicates = 0,
    this.lat,
    this.lng,
    this.hasPhoto = true,
    this.closedAt,
    List<MComment>? comments,
    List<MLog>? log,
    this.block,
  }) : comments = comments ?? [],
       log = log ?? [];

  String id;
  int number;
  String title;
  String description;
  String categoryId;
  String otherCategory;
  String placeId;
  String room;

  /// urgent | medium | low
  String priority;

  /// new | assigned | in_progress | closed
  String status;
  String reporterId;
  String? technicianId;
  bool isPublic;
  int duplicates;
  double? lat;
  double? lng;
  bool hasPhoto;
  DateTime createdAt;
  DateTime? closedAt;
  List<MComment> comments;
  List<MLog> log;
  MBlock? block;

  String get code => 'FX-$number';
}

class MNotif {
  MNotif({
    required this.id,
    required this.userId,
    required this.icon,
    required this.text,
    required this.at,
    this.unread = true,
    this.ticketId,
  });

  String id;
  String userId;
  String icon;
  String text;
  DateTime at;
  bool unread;
  String? ticketId;
}

/// Erreur renvoyée par l'API : même forme que le vrai backend.
class ApiError implements Exception {
  ApiError(this.status, this.code, this.message, [this.details]);

  final int status;
  final String code;
  final String message;
  final Map<String, List<String>>? details;
}

class MockResponse {
  const MockResponse(this.status, [this.body]);

  final int status;
  final Object? body;
}
