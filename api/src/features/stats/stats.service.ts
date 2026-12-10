import { Category } from '../categories/category.model.js';
import { Place } from '../places/place.model.js';
import Ticket from '../tickets/ticket.model.js';
import { User } from '../auth/user.model.js';

const DAY_MS = 24 * 60 * 60 * 1000;

/** Agrégats calculés par MongoDB pour la période demandée. */
export async function getStats(days: number, period?: {from?: Date; to?: Date; all?: boolean}) {
  const since = period?.from ?? new Date(Date.now() - days * DAY_MS);
  const match = period?.all ? {} : { createdAt: period?.to ? { $gte: since, $lt: period.to } : { $gte: since } };

  const [aggregate, places, categories, technicians] = await Promise.all([
    Ticket.aggregate([
      { $match: match },
      { $facet: {
        totals: [{ $group: {
          _id: null,
          total: { $sum: 1 },
          closed: { $sum: { $cond: [{ $and: [{ $eq: ['$status', 'closed'] }, { $ne: [{ $ifNull: ['$closedAt', null] }, null] }] }, 1, 0] } },
          averageMs: { $avg: { $cond: [{ $and: [{ $eq: ['$status', 'closed'] }, { $ne: [{ $ifNull: ['$closedAt', null] }, null] }] }, { $subtract: ['$closedAt', '$createdAt'] }, null] } },
        } }],
        places: [{ $group: { _id: '$place', count: { $sum: 1 } } }],
        categories: [{ $group: { _id: '$category', count: { $sum: 1 } } }],
        statuses: [{ $group: { _id: { status: '$status', blocked: { $ne: [{ $ifNull: ['$block', null] }, null] } }, count: { $sum: 1 } } }],
        technicians: [{ $match: { technician: { $ne: null } } }, { $group: { _id: '$technician', active: { $sum: { $cond: [{ $in: ['$status', ['assigned', 'in_progress']] }, 1, 0] } }, closed: { $sum: { $cond: [{ $eq: ['$status', 'closed'] }, 1, 0] } } } }],
      } },
    ]),
    Place.find().select('name').lean(),
    Category.find().select('name').lean(),
    User.find({ role: 'technician' }).select('name').lean(),
  ]);

  // Clés = noms affichés dans l'application, jamais les ObjectId.
  const placeNames = new Map(places.map((place) => [String(place._id), place.name]));
  const categoryNames = new Map(categories.map((category) => [String(category._id), category.name]));

  const placeCounts = new Map([...placeNames.values()].map((name) => [name, 0]));
  const categoryCounts = new Map();
  for (const row of aggregate[0]?.places ?? []) {
    const name = placeNames.get(String(row._id));
    if (name !== undefined) placeCounts.set(name, (placeCounts.get(name) ?? 0) + row.count);
  }
  for (const row of aggregate[0]?.categories ?? []) {
    const name = categoryNames.get(String(row._id));
    if (name !== undefined) categoryCounts.set(name, (categoryCounts.get(name) ?? 0) + row.count);
  }
  const totals = aggregate[0]?.totals[0];
  const total = totals?.total ?? 0;
  const resolutionRate = total === 0 ? 0 : Math.round((totals.closed * 100) / total);
  const averageResolutionHours = Math.round(((totals?.averageMs ?? 0) / 3600000) * 10) / 10;

  const statusCounts = { fresh: 0, active: 0, closed: 0, blocked: 0 };
  for (const row of aggregate[0]?.statuses ?? []) {
    if (row._id.status === 'new') statusCounts.fresh += row.count;
    if (['assigned', 'in_progress'].includes(row._id.status)) statusCounts.active += row.count;
    if (row._id.status === 'closed') statusCounts.closed += row.count;
    if (row._id.blocked && row._id.status !== 'closed') statusCounts.blocked += row.count;
  }
  const team = (aggregate[0]?.technicians ?? []).map(row => ({
    id: String(row._id), name: technicians.find(t => String(t._id) === String(row._id))?.name ?? 'Technicien', active: row.active, closed: row.closed,
  })).sort((a, b) => a.name.localeCompare(b.name));
  return {
    ...(period ? { statusCounts, team } : {}),
    days,
    total,
    resolutionRate,
    averageResolutionHours,
    byPlace: Object.fromEntries(placeCounts),
    byCategory: Object.fromEntries(categoryCounts),
  };
}
