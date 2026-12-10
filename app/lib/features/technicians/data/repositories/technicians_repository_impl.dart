import '../../../../core/network/error_mapper.dart';
import '../../../../core/result/result.dart';
import '../../domain/entities/technician.dart';
import '../../domain/repositories/technicians_repository.dart';
import '../datasources/technicians_remote_datasource.dart';

class TechniciansRepositoryImpl implements TechniciansRepository {
  const TechniciansRepositoryImpl(this._remote);
  final TechniciansRemoteDataSource _remote;

  @override
  Future<Result<List<Technician>>> list() =>
      guard<List<Technician>>(() => _remote.list());

  @override
  Future<Result<List<Technician>>> people() =>
      guard<List<Technician>>(() => _remote.people());

  @override
  Future<Result<TechnicianDetail>> detail(String id) =>
      guard<TechnicianDetail>(() => _remote.detail(id));

  @override
  Future<Result<Technician>> create({
    required String name,
    required String email,
    required List<String> specialties,
  }) => guard<Technician>(() => _remote.create(name, email, specialties));

  @override
  Future<Result<Technician>> setRole({
    required String userId,
    required String role,
  }) => guard<Technician>(() => _remote.setRole(userId, role));
}
