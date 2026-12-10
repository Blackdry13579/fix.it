import 'package:dio/dio.dart';
import '../../../../core/network/paged_list.dart';

import '../models/category_model.dart';

class CategoriesRemoteDataSource {
  const CategoriesRemoteDataSource(this._dio);
  final Dio _dio;

  CategoryModel _one(Response<dynamic> r) => CategoryModel.fromJson(
    (r.data as Map<String, dynamic>)['data'] as Map<String, dynamic>,
  );

  Future<List<CategoryModel>> list() async {
    return [
      for (final e in await getAllPages(_dio, '/categories'))
        CategoryModel.fromJson(e),
    ];
  }

  Future<CategoryModel> create(String name, String icon) async => _one(
    await _dio.post<dynamic>('/categories', data: {'name': name, 'icon': icon}),
  );

  Future<CategoryModel> update(String id, String name, String icon) async =>
      _one(
        await _dio.patch<dynamic>(
          '/categories/$id',
          data: {'name': name, 'icon': icon},
        ),
      );

  Future<void> delete(String id) => _dio.delete<dynamic>('/categories/$id');
}
