import 'package:dio/dio.dart';
import 'package:fixit_app/core/network/paged_list.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('charge toutes les pages en conservant les filtres', () async {
    final dio = Dio();
    final pages = <int>[];
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          final page = options.queryParameters['page'] as int;
          pages.add(page);
          expect(options.queryParameters['categoryId'], 'cat1');
          expect(options.queryParameters['limit'], 100);
          final data = page == 1
              ? List.generate(100, (i) => {'id': i})
              : [
                  {'id': 100},
                ];
          handler.resolve(
            Response<dynamic>(
              requestOptions: options,
              data: {'data': data},
              headers: Headers.fromMap({
                'x-total-count': ['101'],
              }),
            ),
          );
        },
      ),
    );
    final items = await getAllPages(
      dio,
      '/tickets',
      queryParameters: {'categoryId': 'cat1'},
    );
    expect(pages, [1, 2]);
    expect(items.length, 101);
    expect(items.last['id'], 100);
  });

  test('un serveur sans en-tête termine sur une page courte', () async {
    final dio = Dio();
    var calls = 0;
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          calls++;
          handler.resolve(
            Response<dynamic>(
              requestOptions: options,
              data: {
                'data': [
                  {'id': 'one'},
                ],
              },
            ),
          );
        },
      ),
    );
    expect(await getAllPages(dio, '/places'), [
      {'id': 'one'},
    ]);
    expect(calls, 1);
  });

  test('une erreur sur une page ne renvoie pas une liste partielle', () async {
    final dio = Dio();
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          if (options.queryParameters['page'] == 1) {
            handler.resolve(
              Response<dynamic>(
                requestOptions: options,
                data: {
                  'data': List.generate(100, (i) => {'id': i}),
                },
                headers: Headers.fromMap({
                  'x-total-count': ['101'],
                }),
              ),
            );
          } else {
            handler.reject(
              DioException(
                requestOptions: options,
                type: DioExceptionType.connectionError,
              ),
            );
          }
        },
      ),
    );
    await expectLater(
      getAllPages(dio, '/tickets'),
      throwsA(isA<DioException>()),
    );
  });
}
