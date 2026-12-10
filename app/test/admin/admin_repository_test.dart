import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:fixit_app/core/result/result.dart';
import 'package:fixit_app/features/admin/data/admin_repository_impl.dart';
import 'package:fixit_app/features/admin/domain/admin_repository.dart';
import 'package:fixit_app/features/auth/domain/entities/app_user.dart';
import 'package:flutter_test/flutter_test.dart';

class _Adapter implements HttpClientAdapter {
  final requests = <RequestOptions>[];
  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    final user = {
      'id': 'u1',
      'name': 'Nadia',
      'email': 'nadia@example.test',
      'role': 'manager',
    };
    final body = switch ('${options.method} ${options.path}') {
      'GET /users' => {
        'data': [user],
      },
      'POST /users/managers' => {
        'data': {...user, 'temporaryPassword': 'generated-once'},
      },
      'POST /users/u1/role' => {
        'data': {...user, 'role': 'technician'},
      },
      _ => throw StateError('Unexpected request'),
    };
    return ResponseBody.fromString(
      jsonEncode(body),
      200,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
        'x-total-count': ['1'],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  test(
    'admin liste les comptes, crée un responsable et modifie un rôle via API',
    () async {
      final adapter = _Adapter();
      final dio = Dio(BaseOptions(baseUrl: 'https://fixit.invalid'))
        ..httpClientAdapter = adapter;
      final repository = AdminRepositoryImpl(dio);

      final users = (await repository.listUsers() as Ok<List<AppUser>>).value;
      expect(users.single.role, UserRole.manager);
      final manager =
          (await repository.createManager(
                    name: 'Nadia',
                    email: 'nadia@example.test',
                  )
                  as Ok<CreatedManager>)
              .value;
      expect(manager.user.role, UserRole.manager);
      expect(manager.temporaryPassword, 'generated-once');
      expect(
        await repository.updateRole(
          userId: manager.user.id,
          role: UserRole.technician,
        ),
        isA<Ok<void>>(),
      );
      expect(adapter.requests.map((r) => '${r.method} ${r.path}'), [
        'GET /users',
        'POST /users/managers',
        'POST /users/u1/role',
      ]);
      expect(adapter.requests.last.data, {'role': 'technician'});
    },
  );
}
