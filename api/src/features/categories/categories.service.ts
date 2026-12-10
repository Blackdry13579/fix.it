import { isObjectIdParameter } from '../../core/object-id.js';
import { conflict, notFound } from '../../core/errors.js';
import { Category, toCategoryDto } from './category.model.js';

const escapeRegex = (text) => String(text).replace(/[.*+?^${}()|[\]\\]/g, '\\$&');

async function getCategory(id) {
  if (!isObjectIdParameter(id)) throw notFound('Catégorie introuvable.');
  const category = await Category.findById(id);
  if (!category) throw notFound('Catégorie introuvable.');
  return category;
}

async function assertNameFree(name, exceptId = null) {
  const filter: any = { name: { $regex: `^${escapeRegex(name)}$`, $options: 'i' } };
  if (exceptId) filter._id = { $ne: exceptId };
  if (await Category.exists(filter)) throw conflict('Cette catégorie existe déjà.');
}

export async function listCategories(skip: number, limit: number) {
  const [categories, total] = await Promise.all([
    Category.find().sort({ isOther: 1, order: 1, name: 1, _id: 1 }).skip(skip).limit(limit),
    Category.countDocuments(),
  ]);
  return { items: categories.map(toCategoryDto), total };
}

export async function createCategory(data: any) {
  await assertNameFree(data.name);
  const order = await Category.countDocuments({ isOther: false });
  const other = await Category.findOne({ isOther: true });
  if (other && other.order <= order) {
    other.order = order + 1;
    await other.save();
  }
  try {
    return toCategoryDto(await Category.create({ ...data, isOther: false, order }));
  } catch (error) {
    if (error?.code === 11000) throw conflict('Cette catégorie existe déjà.');
    throw error;
  }
}

export async function updateCategory(id: unknown, data: any) {
  const category = await getCategory(id);
  if (category.isOther) throw conflict('« Autre » ne peut pas être modifiée.');
  if (data.name !== undefined) await assertNameFree(data.name, category._id);
  Object.assign(category, data);
  try {
    await category.save();
  } catch (error) {
    if (error?.code === 11000) throw conflict('Cette catégorie existe déjà.');
    throw error;
  }
  return toCategoryDto(category);
}

export async function deleteCategory(id: unknown): Promise<void> {
  const category = await getCategory(id);
  if (category.isOther) throw conflict('« Autre » ne peut pas être supprimée.');
  await Category.deleteOne({ _id: category._id });
}
