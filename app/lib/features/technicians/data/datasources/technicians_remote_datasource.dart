import 'package:dio/dio.dart';
import '../../../../core/network/paged_list.dart';

import '../../../tickets/data/models/ticket_model.dart';
import '../../../tickets/domain/entities/ticket.dart';
import '../../domain/entities/technician.dart';
import '../models/technician_model.dart';

class TechniciansRemoteDataSource {
  const TechniciansRemoteDataSource(this._dio);
  final Dio _dio;

  Map<String, dynamic> _data(Response<dynamic> r) =>
      (r.data as Map<String, dynamic>)['data'] as Map<String, dynamic>;

  Future<List<Technician>> list() async => [
    for (final e in await getAllPages(_dio, '/technicians'))
      TechnicianModel.fromJson(e),
  ];

  Future<List<Technician>> people() async => [
    for (final e in await getAllPages(_dio, '/users'))
      TechnicianModel.fromJson(e),
  ];

  Future<TechnicianDetail> detail(String id) async {
    var currentPage = 1;
    var donePage = 1;
    var currentComplete = false;
    var doneComplete = false;
    final current = <Ticket>[];
    final done = <Ticket>[];
    Technician? technician;
    for (var request = 0; request < 100; request++) {
      final response = await _dio.get<dynamic>(
        '/technicians/$id',
        queryParameters: {
          'currentPage': currentPage,
          'donePage': donePage,
          'limit': 100,
        },
      );
      final d = _data(response);
      technician ??= TechnicianModel.fromJson(
        (d['technician'] as Map<String, dynamic>?) ?? d,
      );
      final pagination = d['pagination'] as Map<String, dynamic>?;
      if (!currentComplete) {
        final items = d['current'] as List;
        current.addAll(
          items.map((t) => TicketModel.fromJson(t as Map<String, dynamic>)),
        );
        final total =
            (pagination?['current'] as Map<String, dynamic>?)?['total'] as int?;
        if (items.isEmpty && total != null && current.length < total) {
          throw DioException(
            requestOptions: response.requestOptions,
            message: 'Liste des interventions incomplète.',
          );
        }
        currentComplete = total == null || current.length >= total;
        if (!currentComplete) currentPage++;
      }
      if (!doneComplete) {
        final items = d['done'] as List;
        done.addAll(
          items.map((t) => TicketModel.fromJson(t as Map<String, dynamic>)),
        );
        final total =
            (pagination?['done'] as Map<String, dynamic>?)?['total'] as int?;
        if (items.isEmpty && total != null && done.length < total) {
          throw DioException(
            requestOptions: response.requestOptions,
            message: 'Historique incomplet.',
          );
        }
        doneComplete = total == null || done.length >= total;
        if (!doneComplete) donePage++;
      }
      if (currentComplete && doneComplete) {
        return TechnicianDetail(
          technician: technician,
          current: current,
          done: done,
        );
      }
    }
    throw DioException(
      requestOptions: RequestOptions(path: '/technicians/$id'),
      message: 'La liste dépasse la limite de chargement.',
    );
  }

  Future<Technician> create(
    String name,
    String email,
    List<String> specialties,
  ) async => TechnicianModel.fromJson(
    _data(
      await _dio.post<dynamic>(
        '/technicians',
        data: {'name': name, 'email': email, 'specialties': specialties},
      ),
    ),
  );

  Future<Technician> setRole(String userId, String role) async =>
      TechnicianModel.fromJson(
        _data(
          await _dio.post<dynamic>('/users/$userId/role', data: {'role': role}),
        ),
      );
}
