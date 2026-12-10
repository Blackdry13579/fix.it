import '../../../../core/result/result.dart';
import '../entities/category.dart';

abstract interface class CategoriesRepository {
  Future<Result<List<Category>>> list();
  Future<Result<Category>> create({required String name, required String icon});
  Future<Result<Category>> update({
    required String id,
    required String name,
    required String icon,
  });
  Future<Result<void>> delete(String id);
}
