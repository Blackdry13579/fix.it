import 'package:dio/dio.dart';
import 'package:fixit_app/core/result/result.dart';
import 'package:fixit_app/core/storage/token_storage.dart';
import 'package:fixit_app/features/auth/data/datasources/auth_remote_datasource.dart';
import 'package:fixit_app/features/auth/data/datasources/social_identity_provider.dart';
import 'package:fixit_app/features/auth/data/models/app_user_model.dart';
import 'package:fixit_app/features/auth/data/repositories/auth_repository_impl.dart';
import 'package:fixit_app/features/auth/domain/entities/app_user.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class MockRemote extends Mock implements AuthRemoteDataSource {}

class MockSocial extends Mock implements SocialIdentityProvider {}

void main() {
  const manager = AppUserModel(
    id: 'manager',
    name: 'Awa',
    email: 'a@example.test',
    role: UserRole.manager,
  );
  const reporter = AppUserModel(
    id: 'reporter',
    name: 'Aminata',
    email: 'b@example.test',
    role: UserRole.reporter,
  );
  late MockRemote remote;
  late MemoryTokenStorage tokens;
  late AuthRepositoryImpl repo;
  setUp(() {
    remote = MockRemote();
    tokens = MemoryTokenStorage();
    repo = AuthRepositoryImpl(remote, tokens);
  });

  Future<void> login(AppUserModel user) async {
    when(() => remote.login(user.email, 'password')).thenAnswer(
      (_) async => SessionDto(
        user: user,
        accessToken: 'access-${user.id}',
        refreshToken: 'refresh-${user.id}',
      ),
    );
    await repo.login(email: user.email, password: 'password');
  }

  void offline() => when(() => remote.me()).thenThrow(
    DioException(
      requestOptions: RequestOptions(path: '/auth/me'),
      type: DioExceptionType.connectionError,
    ),
  );

  test(
    'une session authentifiée est restaurée hors ligne sans effacer les jetons',
    () async {
      await login(manager);
      offline();
      final restored = (await repo.restoreSession() as Ok<AppUser?>).value;
      expect(restored?.id, manager.id);
      expect(restored?.role, manager.role);
      expect(await tokens.readRefreshToken(), 'refresh-manager');
    },
  );

  test('un changement de compte ne restaure pas le profil précédent', () async {
    await login(manager);
    await login(reporter);
    offline();
    final restored = (await repo.restoreSession() as Ok<AppUser?>).value;
    expect(restored?.id, reporter.id);
    expect(restored?.role, reporter.role);
  });

  test('une session révoquée efface jetons et profil', () async {
    await login(manager);
    final options = RequestOptions(path: '/auth/me');
    when(() => remote.me()).thenThrow(
      DioException(
        requestOptions: options,
        response: Response(requestOptions: options, statusCode: 401),
      ),
    );
    expect((await repo.restoreSession() as Ok<AppUser?>).value, isNull);
    expect(await tokens.readAccessToken(), isNull);
    expect(await tokens.readCachedProfile(), isNull);
  });

  test('la déconnexion efface le profil et empêche la restauration', () async {
    await login(manager);
    when(() => remote.logout(any())).thenAnswer((_) async {});
    await repo.logout();
    expect(await tokens.readCachedProfile(), isNull);
    expect((await repo.restoreSession() as Ok<AppUser?>).value, isNull);
  });

  test('une identité sociale vérifiée par l’API établit une session', () async {
    final social = MockSocial();
    final socialRepo = AuthRepositoryImpl(remote, tokens, social);
    when(() => social.signIn('google')).thenAnswer(
      (_) async =>
          const SocialIdentity(idToken: 'jeton-test', nonce: 'nonce-test'),
    );
    when(
      () => remote.socialLogin(
        provider: 'google',
        idToken: 'jeton-test',
        nonce: 'nonce-test',
        acceptedTerms: true,
      ),
    ).thenAnswer(
      (_) async => const SessionDto(
        user: reporter,
        accessToken: 'access-social',
        refreshToken: 'refresh-social',
      ),
    );
    final result = await socialRepo.socialLogin(
      provider: 'google',
      acceptedTerms: true,
    );
    expect((result as Ok<AppUser>).value.id, reporter.id);
    expect(await tokens.readAccessToken(), 'access-social');
    expect(await tokens.readRefreshToken(), 'refresh-social');
  });

  test(
    'une identité sociale refusée par l’API ne remplace pas la session',
    () async {
      await login(manager);
      final social = MockSocial();
      final socialRepo = AuthRepositoryImpl(remote, tokens, social);
      when(() => social.signIn('google')).thenAnswer(
        (_) async =>
            const SocialIdentity(idToken: 'jeton-test', nonce: 'nonce-test'),
      );
      final request = RequestOptions(path: '/auth/oauth/google');
      when(
        () => remote.socialLogin(
          provider: 'google',
          idToken: 'jeton-test',
          nonce: 'nonce-test',
          acceptedTerms: true,
        ),
      ).thenThrow(
        DioException(
          requestOptions: request,
          response: Response(requestOptions: request, statusCode: 401),
        ),
      );
      expect(
        await socialRepo.socialLogin(provider: 'google', acceptedTerms: true),
        isA<Err<AppUser>>(),
      );
      expect(await tokens.readAccessToken(), 'access-manager');
    },
  );
}
