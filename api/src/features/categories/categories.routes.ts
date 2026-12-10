import { Router } from 'express';
import { requireAuth, requireRole } from '../../core/auth.js';
import { asyncHandler } from '../../core/asyncHandler.js';
import { validate } from '../../core/validate.js';
import { createCategorySchema, updateCategorySchema } from './categories.schemas.js';
import { listCategories, createCategory, updateCategory, deleteCategory } from './categories.controller.js';

export const categoriesRouter = Router();
categoriesRouter.get('/', requireAuth, asyncHandler(listCategories));
categoriesRouter.post('/', requireAuth, requireRole('manager', 'admin'), validate(createCategorySchema), asyncHandler(createCategory));
categoriesRouter.patch('/:id', requireAuth, requireRole('manager', 'admin'), validate(updateCategorySchema), asyncHandler(updateCategory));
categoriesRouter.delete('/:id', requireAuth, requireRole('manager', 'admin'), asyncHandler(deleteCategory));
