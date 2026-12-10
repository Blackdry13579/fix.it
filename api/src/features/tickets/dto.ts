function idOf(value: any): string {
  if (!value) return '';
  if (typeof value === 'string') return value;
  if (value._id) return String(value._id);
  if (value.id) return String(value.id);
  return String(value);
}

function commentDto(comment: any, viewerRole: any): any {
  const masked = viewerRole === 'reporter' && comment.authorRole === 'technician';
  return {
    id: idOf(comment._id ?? comment.id),
    authorId: masked ? 'staff' : comment.authorId,
    authorName: masked ? 'Équipe technique' : comment.authorName,
    authorRole: comment.authorRole,
    text: comment.text,
    createdAt: comment.createdAt instanceof Date ? comment.createdAt.toISOString() : new Date(comment.createdAt).toISOString(),
  };
}

function technicianDto(tech: any, activeCount = 0): any {
  if (!tech) return null;
  return {
    id: idOf(tech),
    name: tech.name ?? '',
    specialties: Array.isArray(tech.specialties) ? [...tech.specialties] : [],
    activeCount,
  };
}

export function toTicketDto(ticket: any, viewer: any, { detail = false }: any = {}): any {
  const viewerId = idOf(viewer?._id ?? viewer?.id);
  const viewerRole = viewer?.role;
  const staff = viewerRole !== 'reporter';

  const category = ticket.category && typeof ticket.category === 'object' ? ticket.category : null;
  const place = ticket.place && typeof ticket.place === 'object' ? ticket.place : null;
  const reporter = ticket.reporter && typeof ticket.reporter === 'object' ? ticket.reporter : null;
  const tech = ticket.technician && typeof ticket.technician === 'object' ? ticket.technician : null;

  const reporterId = idOf(ticket.reporter);
  const technicianId = idOf(ticket.technician);
  const isParticipant =
    viewerRole === 'manager' || viewerRole === 'admin' ||
    viewerId === reporterId ||
    (viewerRole === 'technician' && viewerId === technicianId);
  const lat = ticket.latitude;
  const lng = ticket.longitude;
  const hasPosition = lat != null && lng != null && !Number.isNaN(Number(lat)) && !Number.isNaN(Number(lng));

  const dto: any = {
    id: idOf(ticket._id ?? ticket.id),
    code: `FX-${ticket.number}`,
    title: ticket.title,
    description: ticket.description,
    categoryId: idOf(ticket.category),
    categoryName: category?.name ?? 'Autre',
    categoryIcon: category?.icon ?? 'info',
    categoryArt: category?.art ?? 'generic',
    otherCategory: ticket.otherCategory ?? '',
    placeId: idOf(ticket.place),
    placeName: place?.name ?? 'Lieu supprimé',
    room: ticket.room ?? '',
    priority: ticket.priority,
    status: ticket.status,
    isPublic: Boolean(ticket.isPublic),
    isOwn: reporterId === viewerId,
    duplicateCount: ticket.duplicateCount ?? 0,
    hasPosition,
    latitude: hasPosition ? Number(lat) : null,
    longitude: hasPosition ? Number(lng) : null,
    hasPhoto: Boolean(ticket.hasPhoto),
    photoUrl: ticket.photos?.[0] ?? ticket.photoUrl ?? '',
    photos: ticket.photos ?? [],
    createdAt: ticket.createdAt instanceof Date ? ticket.createdAt.toISOString() : new Date(ticket.createdAt).toISOString(),
  };

  if (staff) {
    dto.reporterName = reporter?.name ?? '';
    dto.isBlocked = ticket.block != null;
    const activeCount = typeof ticket._technicianActiveCount === 'number' ? ticket._technicianActiveCount : 0;
    dto.technician = technicianDto(tech, activeCount);
  }

  if (detail) {
    const isParticipantComment = (c) =>
      c.authorRole === 'manager' || c.authorRole === 'admin' || c.authorId === reporterId || c.authorId === technicianId;
    dto.comments = isParticipant
      ? (ticket.comments ?? []).filter(isParticipantComment).map((c) => commentDto(c, viewerRole))
      : [];
    if (staff) {
      dto.log = (ticket.log ?? []).map((l) => ({
        kind: l.kind,
        text: l.text,
        who: l.who ?? '',
        createdAt: l.createdAt instanceof Date ? l.createdAt.toISOString() : new Date(l.createdAt).toISOString(),
      }));
      const block = ticket.block;
      dto.block = block
        ? {
            reason: block.reason,
            note: block.note,
            thread: (block.thread ?? []).filter(isParticipantComment).map((c) => commentDto(c, viewerRole)),
          }
        : null;
    }
  }

  return dto;
}
