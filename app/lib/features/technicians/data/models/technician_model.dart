import '../../../auth/domain/entities/app_user.dart';
import '../../domain/entities/technician.dart';

class TechnicianModel {
  const TechnicianModel._();

  static Technician fromJson(Map<String, dynamic> j) => Technician(
    id: j['id'] as String,
    name: j['name'] as String,
    email: j['email'] as String,
    specialties: [
      for (final s in (j['specialties'] as List? ?? const [])) '$s',
    ],
    since: (j['since'] as String?) ?? '',
    activeCount: (j['activeCount'] as num?)?.toInt() ?? 0,
    maxActive: (j['maxActive'] as num?)?.toInt() ?? 3,
    isAvailable: (j['isAvailable'] as bool?) ?? true,
    closedCount: (j['closedCount'] as num?)?.toInt() ?? 0,
    isTechnician: UserRole.fromApi(j['role'] as String?) == UserRole.technician,
    temporaryPassword: j['temporaryPassword'] as String?,
  );
}
