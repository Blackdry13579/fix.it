import 'package:bloc_test/bloc_test.dart';
import 'package:fixit_app/core/error/failure.dart';
import 'package:fixit_app/core/result/result.dart';
import 'package:fixit_app/features/auth/domain/entities/app_user.dart';
import 'package:fixit_app/features/auth/domain/usecases/auth_usecases.dart';
import 'package:fixit_app/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../helpers/fixtures.dart';

class MockRestore extends Mock implements RestoreSession {}

class MockLogin extends Mock implements Login {}

class MockRegister extends Mock implements Register {}

class MockSocialLogin extends Mock implements SocialLogin {}

class MockUpdateProfile extends Mock implements UpdateProfile {}

class MockLogout extends Mock implements Logout {}

void main() {
  late MockRestore restore;
  late MockLogin login;
  late MockRegister register;
  late MockSocialLogin social;
  late MockUpdateProfile update;
  late MockLogout logout;

  AuthBloc build() => AuthBloc(
    restoreSession: restore,
    login: login,
    register: register,
    socialLogin: social,
    updateProfile: update,
    logout: logout,
  );

  setUp(() {
    restore = MockRestore();
    login = MockLogin();
    register = MockRegister();
    social = MockSocialLogin();
    update = MockUpdateProfile();
    logout = MockLogout();
    when(() => logout()).thenAnswer((_) async {});
  });

  group('AuthSocialLoginRequested', () {
    blocTest<AuthBloc, AuthState>(
      'accepte une identité vérifiée et ouvre une session',
      setUp: () => when(
        () => social(provider: 'google', acceptedTerms: true),
      ).thenAnswer((_) async => const Ok<AppUser>(demoUser)),
      build: build,
      act: (b) => b.add(
        const AuthSocialLoginRequested(provider: 'google', acceptedTerms: true),
      ),
      expect: () => [
        isA<AuthLoggedOut>().having((s) => s.busy, 'busy', true),
        isA<AuthLoggedIn>().having((s) => s.user, 'user', demoUser),
      ],
    );
    blocTest<AuthBloc, AuthState>(
      'affiche l’erreur sans ouvrir de session',
      setUp: () =>
          when(() => social(provider: 'apple', acceptedTerms: true)).thenAnswer(
            (_) async =>
                const Err<AppUser>(ServerFailure('Connexion annulée.')),
          ),
      build: build,
      act: (b) => b.add(
        const AuthSocialLoginRequested(provider: 'apple', acceptedTerms: true),
      ),
      expect: () => [
        isA<AuthLoggedOut>().having((s) => s.busy, 'busy', true),
        isA<AuthLoggedOut>().having(
          (s) => s.fieldErrors['global'],
          'error',
          'Connexion annulée.',
        ),
      ],
    );
    blocTest<AuthBloc, AuthState>(
      'ne démarre pas sans consentement',
      build: build,
      act: (b) => b.add(
        const AuthSocialLoginRequested(
          provider: 'google',
          acceptedTerms: false,
        ),
      ),
      expect: () => [
        isA<AuthLoggedOut>().having((s) => s.fieldErrors, 'error', isNotEmpty),
      ],
      verify: (_) => verifyNever(
        () => social(
          provider: any(named: 'provider'),
          acceptedTerms: any(named: 'acceptedTerms'),
        ),
      ),
    );
  });

  group('AuthStarted', () {
    blocTest<AuthBloc, AuthState>(
      'aucune session : on passe à AuthLoggedOut',
      setUp: () => when(
        () => restore(),
      ).thenAnswer((_) async => const Ok<AppUser?>(null)),
      build: build,
      act: (b) => b.add(const AuthStarted()),
      expect: () => [const AuthLoggedOut()],
    );

    blocTest<AuthBloc, AuthState>(
      'session trouvée : on passe à AuthLoggedIn',
      setUp: () => when(
        () => restore(),
      ).thenAnswer((_) async => const Ok<AppUser?>(demoUser)),
      build: build,
      act: (b) => b.add(const AuthStarted()),
      expect: () => [const AuthLoggedIn(user: demoUser)],
    );
  });

  group('AuthLoginRequested', () {
    blocTest<AuthBloc, AuthState>(
      'champs vides : erreurs sur les champs, pas d’appel au serveur',
      build: build,
      act: (b) => b.add(const AuthLoginRequested(email: '', password: '')),
      expect: () => [
        isA<AuthLoggedOut>().having(
          (s) => s.fieldErrors.keys,
          'champs',
          containsAll(['email', 'password']),
        ),
      ],
      verify: (_) => verifyNever(
        () => login(
          email: any(named: 'email'),
          password: any(named: 'password'),
        ),
      ),
    );

    blocTest<AuthBloc, AuthState>(
      'bons identifiants : busy puis AuthLoggedIn',
      setUp: () => when(
        () =>
            login(email: 'aminata.ouedraogo@campus.bf', password: 'motdepasse'),
      ).thenAnswer((_) async => const Ok(demoUser)),
      build: build,
      act: (b) => b.add(
        const AuthLoginRequested(
          email: ' Aminata.Ouedraogo@campus.bf ',
          password: 'motdepasse',
        ),
      ),
      expect: () => [
        const AuthLoggedOut(busy: true),
        isA<AuthLoggedIn>()
            .having((s) => s.user, 'user', demoUser)
            .having((s) => s.isNew, 'isNew', false),
      ],
    );

    blocTest<AuthBloc, AuthState>(
      'mauvais mot de passe : erreur globale',
      setUp: () =>
          when(
            () => login(
              email: any(named: 'email'),
              password: any(named: 'password'),
            ),
          ).thenAnswer(
            (_) async => const Err(
              UnauthorizedFailure('E-mail ou mot de passe incorrect.'),
            ),
          ),
      build: build,
      act: (b) => b.add(
        const AuthLoginRequested(email: 'a@b.bf', password: 'xxxxxxxx'),
      ),
      expect: () => [
        const AuthLoggedOut(busy: true),
        const AuthLoggedOut(
          fieldErrors: {'global': 'E-mail ou mot de passe incorrect.'},
        ),
      ],
    );
  });

  group('AuthRegisterRequested', () {
    blocTest<AuthBloc, AuthState>(
      'conditions non acceptées : erreur « terms »',
      build: build,
      act: (b) => b.add(
        const AuthRegisterRequested(
          name: 'Aminata Ouédraogo',
          email: 'a@b.bf',
          password: 'motdepasse',
          acceptedTerms: false,
        ),
      ),
      expect: () => [
        isA<AuthLoggedOut>().having((s) => s.fieldErrors.keys, 'champs', [
          'terms',
        ]),
      ],
    );

    blocTest<AuthBloc, AuthState>(
      'succès : AuthLoggedIn avec isNew = true',
      setUp: () => when(
        () => register(
          name: any(named: 'name'),
          email: any(named: 'email'),
          password: any(named: 'password'),
        ),
      ).thenAnswer((_) async => const Ok(demoUser)),
      build: build,
      act: (b) => b.add(
        const AuthRegisterRequested(
          name: 'Aminata Ouédraogo',
          email: 'a@b.bf',
          password: 'motdepasse',
          acceptedTerms: true,
        ),
      ),
      expect: () => [
        const AuthLoggedOut(busy: true),
        const AuthLoggedIn(user: demoUser, isNew: true),
      ],
    );

    blocTest<AuthBloc, AuthState>(
      'e-mail déjà pris : l’erreur va sur le champ e-mail',
      setUp: () =>
          when(
            () => register(
              name: any(named: 'name'),
              email: any(named: 'email'),
              password: any(named: 'password'),
            ),
          ).thenAnswer(
            (_) async =>
                const Err(ConflictFailure('Cet e-mail a déjà un compte.')),
          ),
      build: build,
      act: (b) => b.add(
        const AuthRegisterRequested(
          name: 'Aminata Ouédraogo',
          email: 'a@b.bf',
          password: 'motdepasse',
          acceptedTerms: true,
        ),
      ),
      expect: () => [
        const AuthLoggedOut(busy: true),
        const AuthLoggedOut(
          fieldErrors: {'email': 'Cet e-mail a déjà un compte.'},
        ),
      ],
    );
  });

  group('session', () {
    blocTest<AuthBloc, AuthState>(
      'AuthWelcomeDismissed : isNew repasse à false',
      build: build,
      seed: () => const AuthLoggedIn(user: demoUser, isNew: true),
      act: (b) => b.add(const AuthWelcomeDismissed()),
      expect: () => [const AuthLoggedIn(user: demoUser)],
    );

    blocTest<AuthBloc, AuthState>(
      'AuthLogoutRequested : appelle Logout puis AuthLoggedOut',
      build: build,
      seed: () => const AuthLoggedIn(user: demoUser),
      act: (b) => b.add(const AuthLogoutRequested()),
      expect: () => [isA<AuthLoggedOut>()],
      verify: (_) => verify(() => logout()).called(1),
    );

    blocTest<AuthBloc, AuthState>(
      'AuthSessionExpired : connecté → déconnecté avec un message',
      build: build,
      seed: () => const AuthLoggedIn(user: demoUser),
      act: (b) => b.add(const AuthSessionExpired()),
      expect: () => [
        isA<AuthLoggedOut>().having(
          (s) => s.notice?.text,
          'message',
          contains('expiré'),
        ),
      ],
    );

    blocTest<AuthBloc, AuthState>(
      'AuthFieldEdited : efface l’erreur du champ modifié',
      build: build,
      seed: () =>
          const AuthLoggedOut(fieldErrors: {'email': 'x', 'password': 'y'}),
      act: (b) => b.add(const AuthFieldEdited('email')),
      expect: () => [
        const AuthLoggedOut(fieldErrors: {'password': 'y'}),
      ],
    );
  });

  group('AuthFormCleared', () {
    blocTest<AuthBloc, AuthState>(
      'efface les erreurs du formulaire précédent',
      build: build,
      seed: () => const AuthLoggedOut(
        fieldErrors: {'email': 'Erreur', 'password': 'Erreur'},
      ),
      act: (bloc) => bloc.add(const AuthFormCleared()),
      expect: () => [const AuthLoggedOut()],
    );

    blocTest<AuthBloc, AuthState>(
      'ne change pas une session connectée',
      build: build,
      seed: () => const AuthLoggedIn(user: demoUser),
      act: (bloc) => bloc.add(const AuthFormCleared()),
      expect: () => [],
    );

    blocTest<AuthBloc, AuthState>(
      'ne perturbe pas une connexion en cours',
      build: build,
      seed: () => const AuthLoggedOut(busy: true),
      act: (bloc) => bloc.add(const AuthFormCleared()),
      expect: () => [],
    );
  });

  group('AuthProfileUpdated', () {
    blocTest<AuthBloc, AuthState>(
      'succès : profileVersion augmente',
      setUp: () => when(
        () => update(
          name: any(named: 'name'),
          email: any(named: 'email'),
        ),
      ).thenAnswer((_) async => const Ok(demoUser)),
      build: build,
      seed: () => const AuthLoggedIn(user: demoUser),
      act: (b) => b.add(
        const AuthProfileUpdated(name: 'Aminata Ouédraogo', email: 'a@b.bf'),
      ),
      expect: () => [
        isA<AuthLoggedIn>().having((s) => s.profileVersion, 'version', 1),
      ],
    );

    blocTest<AuthBloc, AuthState>(
      'nom trop court : message, pas d’appel au serveur',
      build: build,
      seed: () => const AuthLoggedIn(user: demoUser),
      act: (b) => b.add(const AuthProfileUpdated(name: 'Al', email: 'a@b.bf')),
      expect: () => [
        isA<AuthLoggedIn>().having((s) => s.notice, 'notice', isNotNull),
      ],
      verify: (_) => verifyNever(
        () => update(
          name: any(named: 'name'),
          email: any(named: 'email'),
        ),
      ),
    );
  });
}
