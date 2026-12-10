import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:sign_in_with_apple/sign_in_with_apple.dart';

import '../../../../core/config/app_config.dart';

class SocialIdentity {
  const SocialIdentity({required this.idToken, required this.nonce, this.name});
  final String idToken;
  final String nonce;
  final String? name;
}

class SocialIdentityException implements Exception {
  const SocialIdentityException(this.message);
  final String message;
}

/// Ouvre uniquement les écrans officiels des fournisseurs. Les secrets restent côté serveur.
class SocialIdentityProvider {
  String? _googleNonce;

  String _newNonce() {
    final random = Random.secure();
    return List.generate(
      32,
      (_) => random.nextInt(256).toRadixString(16).padLeft(2, '0'),
    ).join();
  }

  String _hash(String raw) => sha256.convert(utf8.encode(raw)).toString();

  Future<SocialIdentity> signIn(String provider) async {
    if (provider == 'google') return _google();
    if (provider == 'apple') return _apple();
    throw const SocialIdentityException('Fournisseur de connexion inconnu.');
  }

  Future<SocialIdentity> _google() async {
    if (AppConfig.useMock || AppConfig.googleServerClientId.isEmpty) {
      throw const SocialIdentityException(
        'La connexion Google doit être configurée pour cette application.',
      );
    }
    if (kIsWeb ||
        (defaultTargetPlatform != TargetPlatform.android &&
            defaultTargetPlatform != TargetPlatform.iOS)) {
      throw const SocialIdentityException(
        'La connexion Google est disponible sur Android et iOS.',
      );
    }
    if (defaultTargetPlatform == TargetPlatform.iOS &&
        AppConfig.googleIosClientId.isEmpty) {
      throw const SocialIdentityException(
        'L’identifiant Google iOS doit être configuré.',
      );
    }
    try {
      if (_googleNonce == null) {
        final nonce = _newNonce();
        await GoogleSignIn.instance.initialize(
          serverClientId: AppConfig.googleServerClientId,
          clientId: defaultTargetPlatform == TargetPlatform.iOS
              ? AppConfig.googleIosClientId
              : null,
          nonce: _hash(nonce),
        );
        _googleNonce = nonce;
      }
      final account = await GoogleSignIn.instance.authenticate();
      final idToken = account.authentication.idToken;
      if (idToken == null || idToken.isEmpty) {
        throw const SocialIdentityException(
          'Google n’a pas fourni de preuve de connexion.',
        );
      }
      return SocialIdentity(idToken: idToken, nonce: _googleNonce!);
    } on GoogleSignInException catch (error) {
      if (error.code == GoogleSignInExceptionCode.canceled ||
          error.code == GoogleSignInExceptionCode.interrupted) {
        throw const SocialIdentityException('Connexion Google annulée.');
      }
      throw const SocialIdentityException(
        'Impossible de se connecter avec Google. Vérifiez la configuration et réessayez.',
      );
    }
  }

  Future<SocialIdentity> _apple() async {
    if (AppConfig.useMock) {
      throw const SocialIdentityException(
        'La connexion Apple nécessite l’API réelle.',
      );
    }
    if (kIsWeb ||
        (defaultTargetPlatform != TargetPlatform.android &&
            defaultTargetPlatform != TargetPlatform.iOS)) {
      throw const SocialIdentityException(
        'La connexion Apple est disponible sur Android et iOS.',
      );
    }
    final android = defaultTargetPlatform == TargetPlatform.android;
    final redirect = Uri.tryParse(AppConfig.appleRedirectUrl);
    if (android &&
        (AppConfig.appleServiceId.isEmpty ||
            redirect == null ||
            redirect.scheme != 'https' ||
            redirect.host.isEmpty)) {
      throw const SocialIdentityException(
        'La connexion Apple doit être configurée avec son adresse HTTPS.',
      );
    }
    final nonce = _newNonce();
    final state = _newNonce();
    try {
      final credential = await SignInWithApple.getAppleIDCredential(
        scopes: [
          AppleIDAuthorizationScopes.email,
          AppleIDAuthorizationScopes.fullName,
        ],
        nonce: _hash(nonce),
        state: state,
        webAuthenticationOptions: android
            ? WebAuthenticationOptions(
                clientId: AppConfig.appleServiceId,
                redirectUri: redirect!,
              )
            : null,
      );
      if (credential.state != state) {
        throw const SocialIdentityException(
          'Réponse Apple invalide. Réessayez.',
        );
      }
      final token = credential.identityToken;
      if (token == null || token.isEmpty) {
        throw const SocialIdentityException(
          'Apple n’a pas fourni de preuve de connexion.',
        );
      }
      final name = [credential.givenName, credential.familyName]
          .whereType<String>()
          .where((part) => part.trim().isNotEmpty)
          .join(' ')
          .trim();
      return SocialIdentity(
        idToken: token,
        nonce: nonce,
        name: name.isEmpty ? null : name,
      );
    } on SignInWithAppleAuthorizationException catch (error) {
      if (error.code == AuthorizationErrorCode.canceled) {
        throw const SocialIdentityException('Connexion Apple annulée.');
      }
      throw const SocialIdentityException(
        'Impossible de se connecter avec Apple. Réessayez.',
      );
    } on SignInWithAppleException {
      throw const SocialIdentityException(
        'Impossible de se connecter avec Apple. Vérifiez la configuration.',
      );
    }
  }
}
