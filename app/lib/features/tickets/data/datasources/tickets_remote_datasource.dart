import 'package:dio/dio.dart';

import '../../../../core/network/paged_list.dart';

import '../../domain/entities/ticket.dart';
import '../models/ticket_model.dart';

class TicketsRemoteDataSource {
  const TicketsRemoteDataSource(this._dio);
  final Dio _dio;

  Map<String, dynamic> _data(Response<dynamic> r) =>
      (r.data as Map<String, dynamic>)['data'] as Map<String, dynamic>;

  Ticket _one(Response<dynamic> r) => TicketModel.fromJson(_data(r));

  Future<List<Ticket>> list() async => [
    for (final item in await getAllPages(_dio, '/tickets'))
      TicketModel.fromJson(item),
  ];

  Future<Ticket> get(String id) async =>
      _one(await _dio.get<dynamic>('/tickets/$id'));

  Future<Ticket> create(ReportDraft d) async => _one(
    await _dio.post<dynamic>(
      '/tickets',
      data: {
        'title': d.title,
        'description': d.description,
        'categoryId': d.categoryId,
        'otherCategory': d.otherCategory,
        'placeId': d.placeId,
        'room': d.room,
        'isPublic': d.isPublic,
        'photos': d.photos,
        'hasPhoto': d.hasPhoto,
        if (d.latitude != null) 'latitude': d.latitude,
        if (d.longitude != null) 'longitude': d.longitude,
      },
    ),
  );

  Future<List<Ticket>> duplicates(String categoryId, String placeId) async => [
    for (final item in await getAllPages(
      _dio,
      '/tickets/duplicates',
      queryParameters: {'categoryId': categoryId, 'placeId': placeId},
    ))
      TicketModel.fromJson(item),
  ];

  Future<Ticket> plusOne(String id) async =>
      _one(await _dio.post<dynamic>('/tickets/$id/plusone'));
  Future<Ticket> assign(String id, String technicianId) async => _one(
    await _dio.post<dynamic>(
      '/tickets/$id/assign',
      data: {'technicianId': technicianId},
    ),
  );
  Future<Ticket> start(String id) async =>
      _one(await _dio.post<dynamic>('/tickets/$id/start'));
  Future<Ticket> close(String id, String note) async => _one(
    await _dio.post<dynamic>('/tickets/$id/close', data: {'note': note}),
  );
  Future<Ticket> block(String id, String reason, String note) async => _one(
    await _dio.post<dynamic>(
      '/tickets/$id/block',
      data: {'reason': reason, 'note': note},
    ),
  );
  Future<Ticket> unblock(String id) async =>
      _one(await _dio.post<dynamic>('/tickets/$id/unblock'));
  Future<Ticket> comment(String id, String text) async => _one(
    await _dio.post<dynamic>('/tickets/$id/comments', data: {'text': text}),
  );
  Future<Ticket> blockMessage(String id, String text) async => _one(
    await _dio.post<dynamic>(
      '/tickets/$id/block/messages',
      data: {'text': text},
    ),
  );
}
