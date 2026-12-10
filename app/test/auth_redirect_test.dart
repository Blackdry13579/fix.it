import 'package:fixit_app/core/router/app_router.dart';
import 'package:fixit_app/features/auth/domain/entities/app_user.dart';
import 'package:fixit_app/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const user = AppUser(
    id: 'u1',
    name: 'Aminata',
    email: 'a@campus.bf',
    role: UserRole.reporter,
  );
  const technician = AppUser(
    id: 'u2',
    name: 'Moussa',
    email: 'm@campus.bf',
    role: UserRole.technician,
  );
  const manager = AppUser(
    id: 'u3',
    name: 'Awa',
    email: 'w@campus.bf',
    role: UserRole.manager,
  );
  const admin = AppUser(
    id: 'u4',
    name: 'Administration',
    email: 'admin@campus.bf',
    role: UserRole.admin,
  );
  const managerPaths = [
    '/stats',
    '/roles',
    '/technicians',
    '/places',
    '/categories',
    '/manager-interventions',
  ];

  group('authRedirect', () {
    test('les rôles du serveur correspondent aux libellés français', () {
      expect(UserRole.fromApi('reporter').label, 'Demandeur');
      expect(UserRole.fromApi('technician').label, 'Technicien');
      expect(UserRole.fromApi('manager').label, 'Responsable');
      expect(UserRole.fromApi('admin').label, 'Administrateur');
    });
    test('pendant le démarrage, tout renvoie vers /splash', () {
      expect(authRedirect(const AuthUnknown(), '/home'), '/splash');
      expect(authRedirect(const AuthUnknown(), '/splash'), isNull);
    });

    test(
      'non connecté : pages publiques permises, le reste renvoie vers /welcome',
      () {
        expect(authRedirect(const AuthLoggedOut(), '/login'), isNull);
        expect(authRedirect(const AuthLoggedOut(), '/home'), '/welcome');
        expect(authRedirect(const AuthLoggedOut(), '/ticket/1'), '/welcome');
      },
    );

    test('connecté : une page publique renvoie vers /home', () {
      expect(authRedirect(const AuthLoggedIn(user: user), '/login'), '/home');
      expect(authRedirect(const AuthLoggedIn(user: user), '/home'), isNull);
    });

    test('nouveau compte : passe par /welcome-done une seule fois', () {
      expect(
        authRedirect(const AuthLoggedIn(user: user, isNew: true), '/register'),
        '/welcome-done',
      );
      expect(
        authRedirect(const AuthLoggedIn(user: user), '/welcome-done'),
        '/home',
      );
    });

    test('ancien lien /exchanges ouvre /my-reports', () {
      expect(
        authRedirect(const AuthLoggedIn(user: user), '/exchanges'),
        '/my-reports',
      );
      expect(
        authRedirect(const AuthLoggedIn(user: user), '/my-reports'),
        isNull,
      );
    });

    test('le demandeur peut ouvrir ses routes, y compris /report', () {
      for (final path in [
        '/home',
        '/my-reports',
        '/ticket/1',
        '/profile',
        '/notifications',
        '/report',
        '/report/success/42',
      ]) {
        expect(
          authRedirect(const AuthLoggedIn(user: user), path),
          isNull,
          reason: path,
        );
      }
    });

    test(
      'le demandeur ne peut pas ouvrir les routes du responsable ou du technicien',
      () {
        for (final path in [...managerPaths, '/technicians/123', '/history']) {
          expect(
            authRedirect(const AuthLoggedIn(user: user), path),
            '/home',
            reason: path,
          );
        }
      },
    );

    test(
      'le technicien ne peut pas ouvrir les routes du responsable ni /report',
      () {
        for (final path in [...managerPaths, '/report', '/report/success/42']) {
          expect(
            authRedirect(const AuthLoggedIn(user: technician), path),
            '/home',
            reason: path,
          );
        }
        expect(
          authRedirect(const AuthLoggedIn(user: technician), '/history'),
          isNull,
        );
      },
    );

    test('le responsable ne peut pas ouvrir /history ni /report', () {
      expect(
        authRedirect(const AuthLoggedIn(user: manager), '/history'),
        '/home',
      );
      expect(
        authRedirect(const AuthLoggedIn(user: manager), '/report'),
        '/home',
      );
      expect(
        authRedirect(
          const AuthLoggedIn(user: manager),
          '/manager-interventions',
        ),
        isNull,
      );
    });

    test('gestion des rôles inaccessible au responsable', () {
      expect(
        authRedirect(const AuthLoggedIn(user: manager), '/roles'),
        '/home',
      );
    });

    test('gestion des utilisateurs réservée à l’administrateur', () {
      for (final account in [user, technician, manager]) {
        expect(
          authRedirect(AuthLoggedIn(user: account), '/admin/users'),
          '/home',
        );
      }
    });

    test(
      'administrateur : accès aux pages du responsable et gestion des utilisateurs',
      () {
        for (final path in [
          '/home',
          '/profile',
          '/notifications',
          '/technicians',
          '/technicians/new',
          '/ticket/1',
          '/my-reports',
          '/manager-interventions',
          '/stats',
          '/places',
          '/admin/users',
        ]) {
          expect(
            authRedirect(const AuthLoggedIn(user: admin), path),
            isNull,
            reason: path,
          );
        }
        for (final path in ['/report', '/history']) {
          expect(
            authRedirect(const AuthLoggedIn(user: admin), path),
            '/home',
            reason: path,
          );
        }
      },
    );
  });
}
