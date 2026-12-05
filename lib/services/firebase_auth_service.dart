import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';

import 'auth_service.dart';

/// Authentification Firebase. Utilisée uniquement si Firebase est initialisé.
class FirebaseAuthService implements AuthService {
  FirebaseAuthService({FirebaseAuth? auth})
    : _auth = auth ?? FirebaseAuth.instance;

  final FirebaseAuth _auth;
  bool _available = false;

  @override
  String? get currentUid => _available ? _auth.currentUser?.uid : null;

  @override
  Stream<String?> get authStateChanges {
    if (!_available) return const Stream<String?>.empty();
    return _auth.authStateChanges().map((User? user) => user?.uid);
  }

  @override
  Future<void> initialize() async {
    _available = Firebase.apps.isNotEmpty;
  }

  @override
  Future<Map<String, String>> authHeaders() async {
    if (!_available) return <String, String>{};
    final String? token = await _auth.currentUser?.getIdToken();
    if (token == null || token.isEmpty) return <String, String>{};
    return <String, String>{'Authorization': 'Bearer $token'};
  }

  @override
  Future<AuthIdentity> signIn({
    required String email,
    required String password,
  }) async {
    try {
      final UserCredential credential = await _auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      final User? user = credential.user;
      if (user == null) {
        throw const AuthException('Connexion impossible. Réessayez.');
      }
      return _identityFromUser(user);
    } on FirebaseAuthException catch (error) {
      throw AuthException(_messageFor(error));
    } catch (_) {
      throw const AuthException(
        'Connexion impossible. Vérifiez votre réseau puis réessayez.',
      );
    }
  }

  @override
  Future<AuthIdentity> signUp({
    required String firstName,
    required String lastName,
    required String username,
    required String email,
    required String password,
  }) async {
    try {
      final UserCredential credential = await _auth
          .createUserWithEmailAndPassword(
            email: email.trim(),
            password: password,
          );
      final User? user = credential.user;
      if (user == null) {
        throw const AuthException('Création du compte impossible.');
      }
      final String displayName = <String>[
        firstName.trim(),
        lastName.trim(),
      ].where((String part) => part.isNotEmpty).join(' ');
      if (displayName.isNotEmpty) {
        await user.updateDisplayName(displayName);
      }
      return _identityFromUser(
        user,
        firstName: firstName,
        lastName: lastName,
        username: username,
      );
    } on FirebaseAuthException catch (error) {
      throw AuthException(_messageFor(error));
    } catch (_) {
      throw const AuthException(
        'Création du compte impossible. Vérifiez votre réseau puis réessayez.',
      );
    }
  }

  @override
  Future<void> sendPasswordReset(String email) async {
    try {
      await _auth.sendPasswordResetEmail(email: email.trim());
    } on FirebaseAuthException catch (error) {
      throw AuthException(_messageFor(error));
    } catch (_) {
      throw const AuthException(
        'Envoi de l’email impossible. Vérifiez votre réseau puis réessayez.',
      );
    }
  }

  @override
  Future<void> signOut() async {
    if (!_available) return;
    await _auth.signOut();
  }

  @override
  Future<AuthIdentity?> restore() async {
    if (!_available) return null;
    final User? user = _auth.currentUser;
    if (user == null) return null;
    return _identityFromUser(user);
  }

  AuthIdentity _identityFromUser(
    User user, {
    String? firstName,
    String? lastName,
    String? username,
  }) {
    String first = firstName?.trim() ?? '';
    String last = lastName?.trim() ?? '';

    if (first.isEmpty) {
      final List<String> parts = (user.displayName ?? '')
          .trim()
          .split(RegExp(r'\s+'))
          .where((String part) => part.isNotEmpty)
          .toList();
      first = parts.isNotEmpty ? parts.first : '';
      last = parts.length > 1 ? parts.sublist(1).join(' ') : '';
    }

    final String email = user.email ?? '';
    // Le pseudo n'est fourni qu'à l'inscription. Le déduire du prénom ou de
    // l'email écraserait le pseudo choisi par le joueur avec une valeur
    // fabriquée à la reconnexion.
    final String resolvedUsername = (username ?? '').trim();

    return AuthIdentity(
      uid: user.uid,
      email: email,
      firstName: first,
      lastName: last,
      username: resolvedUsername,
    );
  }

  String _messageFor(FirebaseAuthException error) {
    switch (error.code) {
      case 'invalid-email':
        return 'Adresse email invalide.';
      case 'user-disabled':
        return 'Ce compte a été désactivé.';
      case 'user-not-found':
      case 'wrong-password':
      case 'invalid-credential':
        return 'Email ou mot de passe incorrect.';
      case 'email-already-in-use':
        return 'Un compte existe déjà avec cette adresse email.';
      case 'weak-password':
        return 'Le mot de passe doit contenir au moins 6 caractères.';
      case 'too-many-requests':
        return 'Trop de tentatives. Réessayez dans quelques minutes.';
      case 'network-request-failed':
        return 'Connexion impossible. Vérifiez votre réseau.';
      case 'operation-not-allowed':
        return 'Méthode de connexion désactivée dans Firebase.';
      default:
        return 'Connexion impossible. Réessayez.';
    }
  }
}
