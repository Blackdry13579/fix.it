import '../../../../core/result/result.dart';
import '../entities/technician.dart';
import '../repositories/technicians_repository.dart';

class GetTechnicians {
  const GetTechnicians(this._repo);
  final TechniciansRepository _repo;
  Future<Result<List<Technician>>> call() => _repo.list();
}

class GetPeople {
  const GetPeople(this._repo);
  final TechniciansRepository _repo;
  Future<Result<List<Technician>>> call() => _repo.people();
}

class GetTechnicianDetail {
  const GetTechnicianDetail(this._repo);
  final TechniciansRepository _repo;
  Future<Result<TechnicianDetail>> call(String id) => _repo.detail(id);
}

class CreateTechnician {
  const CreateTechnician(this._repo);
  final TechniciansRepository _repo;
  Future<Result<Technician>> call({
    required String name,
    required String email,
    required List<String> specialties,
  }) => _repo.create(name: name, email: email, specialties: specialties);
}

class ChangeUserRole {
  const ChangeUserRole(this._repo);
  final TechniciansRepository _repo;
  Future<Result<Technician>> call({
    required String userId,
    required String role,
  }) => _repo.setRole(userId: userId, role: role);
}
