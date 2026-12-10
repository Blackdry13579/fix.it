import '../../../../core/network/error_mapper.dart';
import '../../../../core/result/result.dart';
import '../../domain/entities/category.dart';
import '../../domain/repositories/categories_repository.dart';
import '../datasources/categories_remote_datasource.dart';

class CategoriesRepositoryImpl implements CategoriesRepository {
  const CategoriesRepositoryImpl(this._remote);
  final CategoriesRemoteDataSource _remote;

  @override
  Future<Result<List<Category>>> list() =>
      guard<List<Category>>(() => _remote.list());

  @override
  Future<Result<Category>> create({
    required String name,
    required String icon,
  }) => guard<Category>(() => _remote.create(name, icon));

  @override
  Future<Result<Category>> update({
    required String id,
    required String name,
    required String icon,
  }) => guard<Category>(() => _remote.update(id, name, icon));

  @override
  Future<Result<void>> delete(String id) =>
      guard<void>(() => _remote.delete(id));
}
