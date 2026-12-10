import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/bloc/notice.dart';
import '../../../../core/error/failure.dart';
import '../../../../core/result/result.dart';
import '../../../../core/utils/format.dart';
import '../../domain/entities/app_user.dart';
import '../../../tickets/domain/usecases/tickets_usecases.dart'
    show ClearTicketsCache;
import '../../domain/usecases/auth_usecases.dart';

// ------------------------------------------------------------------ événements
sealed class AuthEvent extends Equatable {
  const AuthEvent();
  @override
  List<Object?> get props => [];
}

/// Au démarrage : y a-t-il déjà une session sur l'appareil ?
final class AuthStarted extends AuthEvent {
  const AuthStarted();
}

final class AuthLoginRequested extends AuthEvent {
  const AuthLoginRequested({required this.email, required this.password});
  final String email;
  final String password;
  @override
  List<Object?> get props => [email, password];
}

final class AuthRegisterRequested extends AuthEvent {
  const AuthRegisterRequested({
    required this.name,
    required this.email,
    required this.password,
    required this.acceptedTerms,
  });
  final String name;
  final String email;
  final String password;
  final bool acceptedTerms;
  @override
  List<Object?> get props => [name, email, password, acceptedTerms];
}

final class AuthSocialLoginRequested extends AuthEvent {
  const AuthSocialLoginRequested({
    required this.provider,
    required this.acceptedTerms,
  });
  final String provider;
  final bool acceptedTerms;
  @override
  List<Object?> get props => [provider, acceptedTerms];
}

/// La personne tape dans un champ : on efface l'erreur de ce champ.
final class AuthFieldEdited extends AuthEvent {
  const AuthFieldEdited(this.field);
  final String field;
  @override
  List<Object?> get props => [field];
}

/// Un nouveau formulaire commence sans erreurs provenant d'une autre page.
final class AuthFormCleared extends AuthEvent {
  const AuthFormCleared();
}

final class AuthLogoutRequested extends AuthEvent {
  const AuthLogoutRequested();
}

/// L'API a refusé le renouvellement des jetons : la session est terminée.
final class AuthSessionExpired extends AuthEvent {
  const AuthSessionExpired();
}

/// Après la page « Compte créé » : on entre dans l'app.
final class AuthWelcomeDismissed extends AuthEvent {
  const AuthWelcomeDismissed();
}

final class AuthProfileUpdated extends AuthEvent {
  const AuthProfileUpdated({
    required this.name,
    required this.email,
    this.currentPassword,
    this.newPassword,
  });
  final String name;
  final String email;
  final String? currentPassword;
  final String? newPassword;
  @override
  List<Object?> get props => [name, email, currentPassword, newPassword];
}

// ------------------------------------------------------------------ états
sealed class AuthState extends Equatable {
  const AuthState();
  @override
  List<Object?> get props => [];
}

/// On ne sait pas encore (lecture des jetons en cours).
final class AuthUnknown extends AuthState {
  const AuthUnknown();
}

final class AuthLoggedOut extends AuthState {
  const AuthLoggedOut({
    this.busy = false,
    this.fieldErrors = const {},
    this.notice,
  });

  final bool busy;

  /// champ -> message. La clé « global » = erreur qui ne concerne pas un champ.
  final Map<String, String> fieldErrors;
  final Notice? notice;

  @override
  List<Object?> get props => [busy, fieldErrors, notice];
}

final class AuthLoggedIn extends AuthState {
  const AuthLoggedIn({
    required this.user,
    this.isNew = false,
    this.notice,
    this.profileVersion = 0,
    this.profileErrors = const {},
  });

  final AppUser user;

  /// Vient de créer son compte : on montre la page « Compte créé ».
  final bool isNew;
  final Notice? notice;

  /// Augmente à chaque sauvegarde réussie du profil (les feuilles s'en servent pour se fermer).
  final int profileVersion;
  final Map<String, String> profileErrors;

  AuthLoggedIn copyWith({
    AppUser? user,
    bool? isNew,
    Notice? notice,
    int? profileVersion,
    Map<String, String>? profileErrors,
  }) => AuthLoggedIn(
    user: user ?? this.user,
    isNew: isNew ?? this.isNew,
    notice: notice,
    profileVersion: profileVersion ?? this.profileVersion,
    profileErrors: profileErrors ?? this.profileErrors,
  );

  @override
  List<Object?> get props => [
    user,
    isNew,
    notice,
    profileVersion,
    profileErrors,
  ];
}

// ------------------------------------------------------------------ bloc
class AuthBloc extends Bloc<AuthEvent, AuthState> {
  AuthBloc({
    required RestoreSession restoreSession,
    required Login login,
    required Register register,
    SocialLogin? socialLogin,
    required UpdateProfile updateProfile,
    required Logout logout,
    ClearTicketsCache? clearTicketsCache,
  }) : _clearTicketsCache = clearTicketsCache,
       _restoreSession = restoreSession,
       _login = login,
       _register = register,
       _socialLogin = socialLogin,
       _updateProfile = updateProfile,
       _logout = logout,
       super(const AuthUnknown()) {
    on<AuthStarted>(_onStarted);
    on<AuthLoginRequested>(_onLogin);
    on<AuthRegisterRequested>(_onRegister);
    on<AuthSocialLoginRequested>(_onSocialLogin);
    on<AuthFieldEdited>(_onFieldEdited);
    on<AuthFormCleared>(_onFormCleared);
    on<AuthLogoutRequested>(_onLogout);
    on<AuthSessionExpired>(_onExpired);
    on<AuthWelcomeDismissed>(_onWelcomeDismissed);
    on<AuthProfileUpdated>(_onProfileUpdated);
  }

  final RestoreSession _restoreSession;
  final Login _login;
  final Register _register;
  final SocialLogin? _socialLogin;
  final UpdateProfile _updateProfile;
  final Logout _logout;
  final ClearTicketsCache? _clearTicketsCache;
  final _notices = NoticeCounter();

  Future<void> _onStarted(AuthStarted event, Emitter<AuthState> emit) async {
    final res = await _restoreSession();
    switch (res) {
      case Ok(:final value):
        emit(value == null ? const AuthLoggedOut() : AuthLoggedIn(user: value));
      case Err():
        emit(const AuthLoggedOut());
    }
  }

  Future<void> _onLogin(AuthLoginRequested e, Emitter<AuthState> emit) async {
    final errors = <String, String>{};
    if (!isValidEmail(e.email)) {
      errors['email'] = 'Entrez une adresse e-mail valide.';
    }
    if (e.password.isEmpty) errors['password'] = 'Entrez votre mot de passe.';
    if (errors.isNotEmpty) {
      emit(
        AuthLoggedOut(
          fieldErrors: errors,
          notice: _notices.make('Corrigez les champs en rouge'),
        ),
      );
      return;
    }
    emit(const AuthLoggedOut(busy: true));
    final res = await _login(
      email: e.email.trim().toLowerCase(),
      password: e.password,
    );
    switch (res) {
      case Ok(:final value):
        emit(
          AuthLoggedIn(
            user: value,
            notice: _notices.make('Bienvenue ${firstName(value.name)}'),
          ),
        );
      case Err(:final failure):
        emit(AuthLoggedOut(fieldErrors: {'global': failure.message}));
    }
  }

  Future<void> _onSocialLogin(
    AuthSocialLoginRequested e,
    Emitter<AuthState> emit,
  ) async {
    final current = state;
    if (current is AuthLoggedOut && current.busy) return;
    if (!e.acceptedTerms || _socialLogin == null) {
      emit(
        const AuthLoggedOut(
          fieldErrors: {'global': 'La connexion demandée est indisponible.'},
        ),
      );
      return;
    }
    emit(const AuthLoggedOut(busy: true));
    final res = await _socialLogin(
      provider: e.provider,
      acceptedTerms: e.acceptedTerms,
    );
    switch (res) {
      case Ok(:final value):
        emit(
          AuthLoggedIn(
            user: value,
            notice: _notices.make('Bienvenue ${firstName(value.name)}'),
          ),
        );
      case Err(:final failure):
        emit(AuthLoggedOut(fieldErrors: {'global': failure.message}));
    }
  }

  Future<void> _onRegister(
    AuthRegisterRequested e,
    Emitter<AuthState> emit,
  ) async {
    final errors = <String, String>{};
    if (e.name.trim().length < 3) errors['name'] = 'Entrez votre nom complet.';
    if (!isValidEmail(e.email)) {
      errors['email'] = 'Entrez une adresse e-mail valide.';
    }
    if (e.password.length < 8) errors['password'] = '8 caractères au minimum.';
    if (!e.acceptedTerms) {
      errors['terms'] = 'Vous devez accepter les conditions.';
    }
    if (errors.isNotEmpty) {
      emit(
        AuthLoggedOut(
          fieldErrors: errors,
          notice: _notices.make('Corrigez les champs en rouge'),
        ),
      );
      return;
    }
    emit(const AuthLoggedOut(busy: true));
    final res = await _register(
      name: e.name.trim(),
      email: e.email.trim().toLowerCase(),
      password: e.password,
    );
    switch (res) {
      case Ok(:final value):
        emit(AuthLoggedIn(user: value, isNew: true));
      case Err(:final failure):
        emit(
          AuthLoggedOut(
            fieldErrors: switch (failure) {
              ConflictFailure() => {'email': failure.message},
              ValidationFailure(:final fieldErrors)
                  when fieldErrors.isNotEmpty =>
                fieldErrors,
              _ => {'global': failure.message},
            },
          ),
        );
    }
  }

  void _onFieldEdited(AuthFieldEdited e, Emitter<AuthState> emit) {
    final s = state;
    if (s is! AuthLoggedOut || s.fieldErrors.isEmpty) return;
    final next = Map<String, String>.of(s.fieldErrors)
      ..remove(e.field)
      ..remove('global');
    if (next.length == s.fieldErrors.length) return;
    emit(AuthLoggedOut(fieldErrors: next));
  }

  void _onFormCleared(AuthFormCleared e, Emitter<AuthState> emit) {
    final current = state;
    if (current is! AuthLoggedOut || current.busy) return;
    if (current.fieldErrors.isNotEmpty || current.notice != null) {
      emit(const AuthLoggedOut());
    }
  }

  Future<void> _onLogout(AuthLogoutRequested e, Emitter<AuthState> emit) async {
    await _clearTicketsCache?.call();
    await _logout();
    emit(AuthLoggedOut(notice: _notices.make('À bientôt')));
  }

  Future<void> _onExpired(AuthSessionExpired e, Emitter<AuthState> emit) async {
    await _clearTicketsCache?.call();
    if (state is AuthLoggedIn) {
      emit(
        AuthLoggedOut(
          notice: _notices.make('Votre session a expiré. Reconnectez-vous.'),
        ),
      );
    }
  }

  void _onWelcomeDismissed(AuthWelcomeDismissed e, Emitter<AuthState> emit) {
    final s = state;
    if (s is AuthLoggedIn) emit(s.copyWith(isNew: false));
  }

  Future<void> _onProfileUpdated(
    AuthProfileUpdated e,
    Emitter<AuthState> emit,
  ) async {
    final s = state;
    if (s is! AuthLoggedIn) return;
    final errors = <String>[];
    if (e.name.trim().length < 3) errors.add('Entrez votre nom complet');
    if (!isValidEmail(e.email)) errors.add('Entrez une adresse e-mail valide');
    if (errors.isNotEmpty) {
      emit(s.copyWith(notice: _notices.make(errors.first)));
      return;
    }
    final res = e.newPassword == null
        ? await _updateProfile(
            name: e.name.trim(),
            email: e.email.trim().toLowerCase(),
          )
        : await _updateProfile(
            name: e.name.trim(),
            email: e.email.trim().toLowerCase(),
            currentPassword: e.currentPassword,
            newPassword: e.newPassword,
          );
    switch (res) {
      case Ok(:final value):
        emit(
          s.copyWith(
            user: value,
            notice: _notices.make('Informations enregistrées'),
            profileVersion: s.profileVersion + 1,
            profileErrors: const {},
          ),
        );
      case Err(:final failure):
        emit(
          s.copyWith(
            profileErrors: failure is ValidationFailure
                ? failure.fieldErrors
                : const {},
            notice: _notices.make(
              failure is ValidationFailure && failure.fieldErrors.isNotEmpty
                  ? failure.fieldErrors.values.first
                  : failure.message,
            ),
          ),
        );
    }
  }
}
