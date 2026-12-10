import 'package:dio/dio.dart';
import 'package:fixit_app/features/technicians/data/datasources/technicians_remote_datasource.dart';
import 'package:flutter_test/flutter_test.dart';

Map<String, dynamic> ticket(String id) => {
  'id': id,
  'code': id,
  'title': 'Panne',
  'categoryId': 'c',
  'categoryName': 'Électricité',
  'placeName': 'A',
  'createdAt': '2026-01-01T00:00:00.000Z',
};

void main() {
  test(
    'récupère séparément toutes les pages de chaque liste sans doublons',
    () async {
      final dio = Dio();
      final requests = <String>[];
      dio.interceptors.add(
        InterceptorsWrapper(
          onRequest: (options, handler) {
            final c = options.queryParameters['currentPage'] as int;
            final d = options.queryParameters['donePage'] as int;
            requests.add('$c:$d');
            final current = c == 1 ? [ticket('c1')] : [ticket('c2')];
            final done = d == 1
                ? [ticket('d1')]
                : d == 2
                ? [ticket('d2')]
                : [ticket('d3')];
            handler.resolve(
              Response<dynamic>(
                requestOptions: options,
                data: {
                  'data': {
                    'technician': {
                      'id': 't',
                      'name': 'Tech',
                      'email': 't@example.test',
                      'role': 'technician',
                    },
                    'current': current,
                    'done': done,
                    'pagination': {
                      'current': {'total': 2},
                      'done': {'total': 3},
                    },
                  },
                },
              ),
            );
          },
        ),
      );
      final detail = await TechniciansRemoteDataSource(dio).detail('t');
      expect(requests, ['1:1', '2:2', '2:3']);
      expect(detail.current.map((t) => t.id), ['c1', 'c2']);
      expect(detail.done.map((t) => t.id), ['d1', 'd2', 'd3']);
      expect(detail.technician.name, 'Tech');
    },
  );
}
