import '../../../../core/result/result.dart';
import '../entities/category.dart';
import '../repositories/categories_repository.dart';

class GetCategories {
  const GetCategories(this._repo);
  final CategoriesRepository _repo;
  Future<Result<List<Category>>> call() => _repo.list();
}

class CreateCategory {
  const CreateCategory(this._repo);
  final CategoriesRepository _repo;
  Future<Result<Category>> call({required String name, required String icon}) =>
      _repo.create(name: name, icon: icon);
}

class UpdateCategory {
  const UpdateCategory(this._repo);
  final CategoriesRepository _repo;
  Future<Result<Category>> call({
    required String id,
    required String name,
    required String icon,
  }) => _repo.update(id: id, name: name, icon: icon);
}

class DeleteCategory {
  const DeleteCategory(this._repo);
  final CategoriesRepository _repo;
  Future<Result<void>> call(String id) => _repo.delete(id);
}
