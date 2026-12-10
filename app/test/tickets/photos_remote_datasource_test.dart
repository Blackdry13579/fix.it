import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:fixit_app/core/error/failure.dart';
import 'package:fixit_app/core/result/result.dart';
import 'package:fixit_app/features/tickets/data/datasources/photos_remote_datasource.dart';
import 'package:fixit_app/features/tickets/data/repositories/photos_repository_impl.dart';
import 'package:fixit_app/features/tickets/domain/entities/photo_attachment.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final photo = PhotoAttachment(
    bytes: Uint8List.fromList([1, 2]),
    name: 'photo.jpg',
    mime: 'image/jpeg',
  );

  test('un refus du stockage ne provoque pas une erreur de session', () async {
    final api = Dio();
    api.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          handler.resolve(
            Response<dynamic>(
              requestOptions: options,
              data: {
                'data': {
                  'uploadUrl':
                      'https://api.cloudinary.com/v1_1/test/image/upload',
                  'apiKey': 'test',
                  'timestamp': 1,
                  'signature': 'test',
                  'folder': 'fixit/test',
                },
              },
            ),
          );
        },
      ),
    );
    final storage = Dio();
    storage.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          handler.reject(
            DioException(
              requestOptions: options,
              response: Response<dynamic>(
                requestOptions: options,
                statusCode: 401,
              ),
            ),
          );
        },
      ),
    );
    final repo = PhotosRepositoryImpl(
      PhotosRemoteDataSource(api, storageDio: storage),
    );
    final result = await repo.upload(photo);
    expect(result, isA<Err<String>>());
    expect((result as Err<String>).failure, isA<ServerFailure>());
  });

  test(
    'un refus de connexion de notre API reste une erreur de session',
    () async {
      final api = Dio();
      api.interceptors.add(
        InterceptorsWrapper(
          onRequest: (options, handler) {
            handler.reject(
              DioException(
                requestOptions: options,
                response: Response<dynamic>(
                  requestOptions: options,
                  statusCode: 401,
                ),
              ),
            );
          },
        ),
      );
      final repo = PhotosRepositoryImpl(PhotosRemoteDataSource(api));
      final result = await repo.upload(photo);
      expect((result as Err<String>).failure, isA<UnauthorizedFailure>());
    },
  );
}
