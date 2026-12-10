import mongoose, { type Model } from 'mongoose';

const categorySchema = new mongoose.Schema(
  {
    name: { type: String, required: true, trim: true },
    icon: { type: String, default: 'wrench' },
    art: { type: String, default: 'generic' },
    isOther: { type: Boolean, default: false },
    order: { type: Number, default: 0 },
  },
  { timestamps: true, versionKey: false },
);

categorySchema.index({ name: 1 }, { unique: true, collation: { locale: 'fr', strength: 2 } });
categorySchema.index({ isOther: 1, order: 1, name: 1, _id: 1 });

export const Category = mongoose.model('Category', categorySchema) as Model<any>;

export function toCategoryDto(category: any): any {
  const art = category.art || 'generic';
  return {
    id: category.id ?? String(category._id),
    name: category.name,
    icon: category.icon || 'wrench',
    art,
    // Alias attendu par les DTO de pannes Flutter (categoryArt).
    categoryArt: art,
    isOther: Boolean(category.isOther),
    order: category.order ?? 0,
  };
}
