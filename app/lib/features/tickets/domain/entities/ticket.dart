import 'package:equatable/equatable.dart';

import '../../../auth/domain/entities/app_user.dart';

/// Un seul cycle : Nouveau → Affecté → En cours → Clôturé.
/// Le blocage n'est PAS un statut : c'est une information en plus (voir [BlockInfo]).
enum TicketStatus {
  fresh('new', 'Nouveau'),
  assigned('assigned', 'Affecté'),
  inProgress('in_progress', 'En cours'),
  closed('closed', 'Clôturé');

  const TicketStatus(this.api, this.label);

  final String api;
  final String label;

  static TicketStatus fromApi(String? v) => TicketStatus.values.firstWhere(
    (s) => s.api == v,
    orElse: () => TicketStatus.fresh,
  );
}

enum Priority {
  urgent('urgent', 'Urgent'),
  medium('medium', 'Moyen'),
  low('low', 'Faible');

  const Priority(this.api, this.label);

  final String api;
  final String label;

  static Priority fromApi(String? v) => Priority.values.firstWhere(
    (p) => p.api == v,
    orElse: () => Priority.medium,
  );
}

/// Les 6 raisons possibles d'un blocage (clé de l'API → texte affiché).
const Map<String, String> kBlockReasons = {
  'missing_material': 'Matériel manquant',
  'access': 'Accès',
  'skill': 'Compétence',
  'missing_info': 'Informations manquantes',
  'safety': 'Sécurité',
  'external': 'Externe',
};

class TechRef extends Equatable {
  const TechRef({
    required this.id,
    required this.name,
    required this.specialties,
    required this.activeCount,
  });

  final String id;
  final String name;
  final List<String> specialties;
  final int activeCount;

  @override
  List<Object?> get props => [id, name, specialties, activeCount];
}

class TicketComment extends Equatable {
  const TicketComment({
    required this.id,
    required this.authorId,
    required this.authorName,
    required this.authorRole,
    required this.text,
    required this.createdAt,
  });

  final String id;
  final String authorId;
  final String authorName;
  final UserRole authorRole;
  final String text;
  final DateTime createdAt;

  @override
  List<Object?> get props => [
    id,
    authorId,
    authorName,
    authorRole,
    text,
    createdAt,
  ];
}

class LogEntry extends Equatable {
  const LogEntry({
    required this.kind,
    required this.text,
    required this.who,
    required this.createdAt,
  });

  /// new | assigned | in_progress | closed | blocked | unblocked
  final String kind;
  final String text;
  final String who;
  final DateTime createdAt;

  @override
  List<Object?> get props => [kind, text, who, createdAt];
}

class BlockInfo extends Equatable {
  const BlockInfo({
    required this.reason,
    required this.note,
    required this.thread,
  });

  /// Clé de [kBlockReasons].
  final String reason;
  final String note;
  final List<TicketComment> thread;

  String get reasonLabel => kBlockReasons[reason] ?? reason;

  @override
  List<Object?> get props => [reason, note, thread];
}

class Ticket extends Equatable {
  const Ticket({
    required this.id,
    required this.code,
    required this.title,
    required this.description,
    required this.categoryId,
    required this.categoryName,
    required this.categoryIcon,
    required this.categoryArt,
    required this.otherCategory,
    required this.placeId,
    required this.placeName,
    required this.room,
    required this.priority,
    required this.status,
    required this.isPublic,
    required this.isOwn,
    required this.duplicateCount,
    required this.hasPosition,
    required this.hasPhoto,
    required this.createdAt,
    this.latitude,
    this.longitude,
    this.photoUrl = '',
    this.photos = const [],
    this.reporterName,
    this.isBlocked = false,
    this.technician,
    this.comments = const [],
    this.log = const [],
    this.block,
  });

  final String id;

  /// Numéro lisible (FX-1049).
  final String code;
  final String title;
  final String description;
  final String categoryId;
  final String categoryName;
  final String categoryIcon;
  final String categoryArt;
  final String otherCategory;
  final String placeId;
  final String placeName;
  final String room;
  final Priority priority;
  final TicketStatus status;
  final bool isPublic;

  /// La personne connectée est l'auteur de ce signalement.
  final bool isOwn;
  final int duplicateCount;
  final bool hasPosition;
  final bool hasPhoto;
  final DateTime createdAt;
  final double? latitude;
  final double? longitude;

  /// Chemin de la photo envoyée avec le signalement (vide si aucune photo).
  final String photoUrl;
  final List<String> photos;

  // --- Champs envoyés seulement au technicien et au responsable. Un demandeur ne les reçoit JAMAIS. ---
  final String? reporterName;
  final bool isBlocked;
  final TechRef? technician;
  final List<LogEntry> log;
  final BlockInfo? block;

  final List<TicketComment> comments;

  /// « Salle 2 » ou « Lieu non précisé » quand le demandeur n'a pas choisi de salle.
  String get roomLabel => room.isEmpty ? 'Lieu non précisé' : room;

  bool get isClosed => status == TicketStatus.closed;
  bool get isActive =>
      status == TicketStatus.assigned || status == TicketStatus.inProgress;

  /// « Autre : Ventilateur bruyant » ou le nom de la catégorie.
  String get categoryLabel =>
      otherCategory.isNotEmpty ? 'Autre : $otherCategory' : categoryName;

  @override
  List<Object?> get props => [
    id,
    code,
    title,
    description,
    categoryId,
    categoryName,
    categoryIcon,
    categoryArt,
    otherCategory,
    placeId,
    placeName,
    room,
    priority,
    status,
    isPublic,
    isOwn,
    duplicateCount,
    hasPosition,
    hasPhoto,
    createdAt,
    latitude,
    longitude,
    photoUrl,
    photos,
    reporterName,
    isBlocked,
    technician,
    comments,
    log,
    block,
  ];

  /// Copie partielle : utilisée par la mise à jour optimiste du compteur de doublons.
  Ticket copyWith({int? duplicateCount, String? photoUrl}) => Ticket(
    id: id,
    code: code,
    title: title,
    description: description,
    categoryId: categoryId,
    categoryName: categoryName,
    categoryIcon: categoryIcon,
    categoryArt: categoryArt,
    otherCategory: otherCategory,
    placeId: placeId,
    placeName: placeName,
    room: room,
    priority: priority,
    status: status,
    isPublic: isPublic,
    isOwn: isOwn,
    duplicateCount: duplicateCount ?? this.duplicateCount,
    hasPosition: hasPosition,
    hasPhoto: hasPhoto,
    createdAt: createdAt,
    latitude: latitude,
    longitude: longitude,
    photoUrl: photoUrl ?? this.photoUrl,
    photos: photos,
    reporterName: reporterName,
    isBlocked: isBlocked,
    technician: technician,
    comments: comments,
    log: log,
    block: block,
  );
}

/// Ce que le demandeur remplit dans le formulaire « Nouveau signalement ».
class ReportDraft extends Equatable {
  const ReportDraft({
    required this.title,
    required this.description,
    required this.categoryId,
    required this.otherCategory,
    required this.placeId,
    required this.room,
    this.photos = const [],
    this.latitude,
    this.longitude,
    this.isPublic = true,
  });

  final String title;
  final String description;
  final String categoryId;
  final String otherCategory;
  final String placeId;
  final String room;
  final List<String> photos;

  bool get hasPhoto => photos.isNotEmpty;
  final double? latitude;
  final double? longitude;
  final bool isPublic;

  @override
  List<Object?> get props => [
    title,
    description,
    categoryId,
    otherCategory,
    placeId,
    room,
    photos,
    latitude,
    longitude,
    isPublic,
  ];
}
