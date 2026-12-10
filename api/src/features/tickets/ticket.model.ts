import mongoose, { type Model } from 'mongoose';

const commentSchema = new mongoose.Schema(
  {
    authorId: { type: String, required: true },
    authorName: { type: String, required: true },
    authorRole: { type: String, required: true },
    text: { type: String, required: true },
    createdAt: { type: Date, default: Date.now },
  },
  { _id: true },
);

const logSchema = new mongoose.Schema(
  {
    kind: { type: String, required: true },
    text: { type: String, required: true },
    who: { type: String, default: '' },
    createdAt: { type: Date, default: Date.now },
  },
  { _id: false },
);

const blockSchema = new mongoose.Schema(
  {
    reason: { type: String, required: true },
    note: { type: String, required: true },
    thread: { type: [commentSchema], default: [] },
  },
  { _id: false },
);

const ticketSchema = new mongoose.Schema(
  {
    number: { type: Number, unique: true, index: true },
    title: { type: String, required: true, trim: true },
    description: { type: String, default: 'Pas d’explication.' },
    category: { type: mongoose.Schema.Types.ObjectId, ref: 'Category', required: true },
    otherCategory: { type: String, default: '' },
    place: { type: mongoose.Schema.Types.ObjectId, ref: 'Place', required: true },
    room: { type: String, default: '' },
    priority: { type: String, enum: ['urgent', 'medium', 'low'], default: 'medium' },
    status: { type: String, enum: ['new', 'assigned', 'in_progress', 'closed'], default: 'new' },
    reporter: { type: mongoose.Schema.Types.ObjectId, ref: 'User', required: true },
    technician: { type: mongoose.Schema.Types.ObjectId, ref: 'User', default: null },
    isPublic: { type: Boolean, default: true },
    duplicateCount: { type: Number, default: 0 },
    latitude: { type: Number, default: null },
    longitude: { type: Number, default: null },
    hasPhoto: { type: Boolean, default: false },
    photoUrl: { type: String, default: '' },
    photos: { type: [String], default: [] },
    comments: { type: [commentSchema], default: [] },
    log: { type: [logSchema], default: [] },
    block: { type: blockSchema, default: null },
    closedAt: { type: Date, default: null },
    createdAt: { type: Date, default: Date.now },
  },
  { timestamps: false },
);

ticketSchema.index({ status: 1 });
ticketSchema.index({ reporter: 1 });
ticketSchema.index({ technician: 1 });
ticketSchema.index({ category: 1, place: 1, status: 1 });
ticketSchema.index({ createdAt: 1 });
ticketSchema.index({ technician: 1, status: 1, number: -1, _id: -1 });
ticketSchema.index({ reporter: 1, number: -1, _id: -1 });
ticketSchema.index({ status: 1, number: -1, _id: -1 });
ticketSchema.index({ isPublic: 1, number: -1, _id: -1 });

ticketSchema.set('toJSON', {
  virtuals: true,
  transform(_doc, ret) {
    delete ret._id;
    delete ret.__v;
    return ret;
  },
});

// Auto-increment number via a counter collection.
const counterSchema = new mongoose.Schema(
  { _id: { type: String, required: true }, seq: { type: Number, default: 0 } },
  { timestamps: false },
);
const Counter = (mongoose.models.Counter || mongoose.model('Counter', counterSchema)) as Model<any>;

ticketSchema.pre('validate', async function assignNumber(next) {
  if (this.number != null) return next();
  try {
    const counter = await Counter.findByIdAndUpdate(
      'ticket_number',
      { $inc: { seq: 1 } },
      { new: true, upsert: true },
    );
    this.number = counter.seq;
    next();
  } catch (err) {
    next(err);
  }
});

const Ticket = (mongoose.models.Ticket || mongoose.model('Ticket', ticketSchema)) as Model<any>;
export default Ticket;
