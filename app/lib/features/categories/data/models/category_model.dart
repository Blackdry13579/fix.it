import '../../domain/entities/category.dart';

class CategoryModel extends Category {
  const CategoryModel({
    required super.id,
    required super.name,
    required super.icon,
    required super.art,
    required super.isOther,
  });

  factory CategoryModel.fromJson(Map<String, dynamic> j) => CategoryModel(
    id: j['id'] as String,
    name: j['name'] as String,
    icon: (j['icon'] as String?) ?? 'wrench',
    art: (j['art'] as String?) ?? 'generic',
    isOther: (j['isOther'] as bool?) ?? false,
  );
}
