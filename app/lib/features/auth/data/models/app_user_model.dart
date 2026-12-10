import '../../domain/entities/app_user.dart';

class AppUserModel extends AppUser {
  const AppUserModel({
    required super.id,
    required super.name,
    required super.email,
    required super.role,
    super.specialties,
    super.since,
  });

  factory AppUserModel.fromJson(Map<String, dynamic> json) => AppUserModel(
    id: json['id'] as String,
    name: json['name'] as String,
    email: json['email'] as String,
    role: UserRole.fromApi(json['role'] as String?),
    specialties: [
      for (final s in (json['specialties'] as List? ?? const [])) '$s',
    ],
    since: (json['since'] as String?) ?? '',
  );
}
