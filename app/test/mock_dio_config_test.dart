import 'package:fixit_app/core/network/dio_client.dart';
import 'package:fixit_app/core/storage/token_storage.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'le mode démonstration fonctionne sans adresse API configurée',
    () async {
      final dio = createDio(
        tokenStorage: MemoryTokenStorage(),
        onSessionExpired: () {},
        mockLatency: Duration.zero,
      );
      final response = await dio.post<dynamic>(
        '/auth/login',
        data: {
          'email': 'aminata.ouedraogo@campus.bf',
          'password': 'motdepasse',
        },
      );
      expect(response.statusCode, 200);
      expect(response.data['data']['user']['role'], 'reporter');
    },
  );
}
