import '../../../auth/domain/entities/app_user.dart';
import '../../domain/entities/ticket.dart';

TicketComment _comment(Map<String, dynamic> j) => TicketComment(
  id: j['id'] as String,
  authorId: j['authorId'] as String,
  authorName: j['authorName'] as String,
  authorRole: UserRole.fromApi(j['authorRole'] as String?),
  text: j['text'] as String,
  createdAt: DateTime.parse(j['createdAt'] as String),
);

List<TicketComment> _comments(Object? raw) => [
  for (final c in (raw as List? ?? const []))
    _comment(c as Map<String, dynamic>),
];

/// Transforme le JSON de l'API en [Ticket]. Les champs réservés au personnel sont facultatifs.
class TicketModel {
  const TicketModel._();

  static Ticket fromJson(Map<String, dynamic> j) {
    final tech = j['technician'] as Map<String, dynamic>?;
    final block = j['block'] as Map<String, dynamic>?;
    return Ticket(
      id: j['id'] as String,
      code: j['code'] as String,
      title: j['title'] as String,
      description: (j['description'] as String?) ?? '',
      categoryId: j['categoryId'] as String,
      categoryName: j['categoryName'] as String,
      categoryIcon: (j['categoryIcon'] as String?) ?? 'wrench',
      categoryArt: (j['categoryArt'] as String?) ?? 'generic',
      otherCategory: (j['otherCategory'] as String?) ?? '',
      placeId: (j['placeId'] as String?) ?? '',
      placeName: j['placeName'] as String,
      room: (j['room'] as String?) ?? '',
      priority: Priority.fromApi(j['priority'] as String?),
      status: TicketStatus.fromApi(j['status'] as String?),
      isPublic: (j['isPublic'] as bool?) ?? true,
      isOwn: (j['isOwn'] as bool?) ?? false,
      duplicateCount: (j['duplicateCount'] as num?)?.toInt() ?? 0,
      hasPosition: (j['hasPosition'] as bool?) ?? false,
      hasPhoto: (j['hasPhoto'] as bool?) ?? false,
      photoUrl: (j['photoUrl'] as String?) ?? '',
      photos: (j['photos'] as List? ?? const []).whereType<String>().toList(),
      createdAt: DateTime.parse(j['createdAt'] as String),
      latitude: (j['latitude'] as num?)?.toDouble(),
      longitude: (j['longitude'] as num?)?.toDouble(),
      reporterName: j['reporterName'] as String?,
      isBlocked: (j['isBlocked'] as bool?) ?? false,
      technician: tech == null
          ? null
          : TechRef(
              id: tech['id'] as String,
              name: tech['name'] as String,
              specialties: [
                for (final s in (tech['specialties'] as List? ?? const []))
                  '$s',
              ],
              activeCount: (tech['activeCount'] as num?)?.toInt() ?? 0,
            ),
      comments: _comments(j['comments']),
      log: [
        for (final l in (j['log'] as List? ?? const []))
          LogEntry(
            kind: (l as Map)['kind'] as String,
            text: l['text'] as String,
            who: l['who'] as String,
            createdAt: DateTime.parse(l['createdAt'] as String),
          ),
      ],
      block: block == null
          ? null
          : BlockInfo(
              reason: block['reason'] as String,
              note: block['note'] as String,
              thread: _comments(block['thread']),
            ),
    );
  }

  /// Forme JSON utilisée par le cache local : `fromJson(toJson(t)) == t`.
  static Map<String, dynamic> toJson(Ticket t) => <String, dynamic>{
    'id': t.id,
    'code': t.code,
    'title': t.title,
    'description': t.description,
    'categoryId': t.categoryId,
    'categoryName': t.categoryName,
    'categoryIcon': t.categoryIcon,
    'categoryArt': t.categoryArt,
    'otherCategory': t.otherCategory,
    'placeId': t.placeId,
    'placeName': t.placeName,
    'room': t.room,
    'priority': t.priority.api,
    'status': t.status.api,
    'isPublic': t.isPublic,
    'isOwn': t.isOwn,
    'duplicateCount': t.duplicateCount,
    'hasPosition': t.hasPosition,
    'hasPhoto': t.hasPhoto,
    'photoUrl': t.photoUrl,
    'photos': t.photos,
    'latitude': t.latitude,
    'longitude': t.longitude,
    'reporterName': t.reporterName,
    'isBlocked': t.isBlocked,
    'technician': t.technician == null
        ? null
        : {
            'id': t.technician!.id,
            'name': t.technician!.name,
            'specialties': t.technician!.specialties,
            'activeCount': t.technician!.activeCount,
          },
    'comments': [
      for (final c in t.comments)
        {
          'id': c.id,
          'authorId': c.authorId,
          'authorName': c.authorName,
          'authorRole': c.authorRole.api,
          'text': c.text,
          'createdAt': c.createdAt.toIso8601String(),
        },
    ],
    'log': [
      for (final l in t.log)
        {
          'kind': l.kind,
          'text': l.text,
          'who': l.who,
          'createdAt': l.createdAt.toIso8601String(),
        },
    ],
    'block': t.block == null
        ? null
        : {
            'reason': t.block!.reason,
            'note': t.block!.note,
            'thread': [
              for (final c in t.block!.thread)
                {
                  'id': c.id,
                  'authorId': c.authorId,
                  'authorName': c.authorName,
                  'authorRole': c.authorRole.api,
                  'text': c.text,
                  'createdAt': c.createdAt.toIso8601String(),
                },
            ],
          },
    'createdAt': t.createdAt.toIso8601String(),
  };
}
