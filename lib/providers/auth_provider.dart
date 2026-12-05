import 'package:flutter/foundation.dart';

import '../models/app_user.dart';
import '../services/api_service.dart';
import '../services/auth_service.dart';

enum AuthStatus { initializing, unauthenticated, authenticating, authenticated }

/// État d'authentification et profil courant.
class AuthProvider extends ChangeNotifier {
  AuthProvider({
    required this.authService,
    required this.apiService,
    this.onSignOut,
  });

  final AuthService authService;
  final ApiService apiService;

  /// Appelé après une déconnexion réussie, pour vider les états dépendants
  /// du compte (historique, classement, session en cours, onglet actif).
  final Future<void> Function()? onSignOut;

  AuthStatus _status = AuthStatus.initializing;
  AppUser? _user;
  String? _error;

  AuthStatus get status => _status;
  AppUser? get user => _user;
  String? get error => _error;
  bool get isAuthenticated => _status == AuthStatus.authenticated;
  bool get isBusy => _status == AuthStatus.authenticating;

  /// Restaure la session existante (auto-login) et charge le profil.
  Future<void> restoreSession() async {
    _error = null;
    _status = AuthStatus.initializing;
    notifyListeners();

    try {
      await authService.initialize();
      final AuthIdentity? identity = await authService.restore();
      if (identity == null) {
        _status = AuthStatus.unauthenticated;
        _user = null;
        notifyListeners();
        return;
      }
      await _finishAuthentication(identity);
    } catch (error) {
      _status = AuthStatus.unauthenticated;
      _user = null;
      _error = _messageFor(error);
      notifyListeners();
    }
  }

  Future<bool> signIn({required String email, required String password}) async {
    _status = AuthStatus.authenticating;
    _error = null;
    notifyListeners();

    try {
      final AuthIdentity identity = await authService.signIn(
        email: email,
        password: password,
      );
      await _finishAuthentication(identity);
      return true;
    } on AuthException catch (error) {
      _status = AuthStatus.unauthenticated;
      _error = error.message;
      notifyListeners();
      return false;
    } catch (error) {
      _status = AuthStatus.unauthenticated;
      _error = _messageFor(error);
      notifyListeners();
      return false;
    }
  }

  Future<bool> signUp({
    required String firstName,
    required String lastName,
    required String username,
    required String email,
    required String password,
  }) async {
    _status = AuthStatus.authenticating;
    _error = null;
    notifyListeners();

    try {
      final AuthIdentity identity = await authService.signUp(
        firstName: firstName,
        lastName: lastName,
        username: username,
        email: email,
        password: password,
      );
      await _finishAuthentication(identity, afterSignUp: true);
      return true;
    } on AuthException catch (error) {
      _status = AuthStatus.unauthenticated;
      _error = error.message;
      notifyListeners();
      return false;
    } catch (error) {
      _status = AuthStatus.unauthenticated;
      _error = _messageFor(error);
      notifyListeners();
      return false;
    }
  }

  Future<bool> sendPasswordReset(String email) async {
    _error = null;
    try {
      await authService.sendPasswordReset(email);
      notifyListeners();
      return true;
    } on AuthException catch (error) {
      _error = error.message;
      notifyListeners();
      return false;
    } catch (error) {
      _error = _messageFor(error);
      notifyListeners();
      return false;
    }
  }

  Future<void> signOut() async {
    try {
      await authService.signOut();
    } catch (_) {
      // La session locale est quand même effacée côté app.
    }
    _user = null;
    _status = AuthStatus.unauthenticated;
    _error = null;

    // Vide les données du compte précédent avant que l'interface ne se
    // reconstruise sur l'écran de connexion.
    try {
      await onSignOut?.call();
    } catch (_) {
      // Un nettoyage partiel ne doit pas empêcher la déconnexion.
    }
    notifyListeners();
  }

  /// Recharge le profil et les points depuis le backend.
  Future<void> refreshProfile() async {
    final AppUser? current = _user;
    if (_status != AuthStatus.authenticated || current == null) return;

    try {
      AppUser fresh = await apiService.getMe();
      if (fresh.uid.isEmpty) {
        fresh = fresh.copyWith(uid: current.uid);
      }
      _user = fresh;
      _error = null;
    } on ApiException catch (error) {
      _error = error.message;
    } catch (_) {
      _error = 'Impossible d’actualiser le profil.';
    }
    notifyListeners();
  }

  void clearError() {
    if (_error == null) return;
    _error = null;
    notifyListeners();
  }

  Future<void> _finishAuthentication(
    AuthIdentity identity, {
    bool afterSignUp = false,
  }) async {
    final String firstName = identity.firstName.trim();
    final String lastName = identity.lastName.trim();
    final String username = identity.username.trim();
    final String email = identity.email.trim();

    final AppUser localFallback = AppUser(
      uid: identity.uid,
      firstName: firstName,
      lastName: lastName,
      username: username,
      email: email,
      createdAt: DateTime.now(),
    );

    AppUser? remote;
    String? apiError;

    // 1. Le profil serveur est la source de vérité (points, rang, code ami).
    try {
      remote = await apiService.getMe();
    } on ApiException catch (error) {
      apiError = error.message;
    } catch (_) {
      apiError = 'Profil synchronisé en local : backend indisponible.';
    }

    if (remote == null) {
      _user = localFallback;
      _error = apiError;
      _status = AuthStatus.authenticated;
      notifyListeners();
      return;
    }

    AppUser resolved = _withFallbacks(remote, localFallback);

    // 2. N'envoyer que des champs non vides. Un pseudo existant n'est jamais
    // remplacé par du vide ; on ne complète que ce qui manque réellement côté
    // serveur (on compare aux valeurs distantes, pas au repli local).
    final String? firstNameToSync = _valueToSync(
      firstName,
      remote.firstName,
      force: afterSignUp,
    );
    final String? lastNameToSync = _valueToSync(
      lastName,
      remote.lastName,
      force: afterSignUp,
    );
    final String? usernameToSync = _valueToSync(username, remote.username);
    final String? emailToSync = _valueToSync(
      email,
      remote.email,
      force: afterSignUp,
    );

    if (firstNameToSync != null ||
        lastNameToSync != null ||
        usernameToSync != null ||
        emailToSync != null) {
      try {
        final AppUser updated = await apiService.updateProfile(
          firstName: firstNameToSync,
          lastName: lastNameToSync,
          username: usernameToSync,
          email: emailToSync,
        );
        resolved = _withFallbacks(updated, localFallback);
      } on ApiException catch (error) {
        apiError ??= error.message;
      } catch (_) {
        apiError ??= 'Profil mis à jour : backend indisponible.';
      }
    }

    _user = resolved;
    _error = apiError;
    _status = AuthStatus.authenticated;
    notifyListeners();
  }

  /// Valeur à envoyer au backend, ou `null` s'il n'y a rien à mettre à jour.
  String? _valueToSync(String value, String current, {bool force = false}) {
    if (value.isEmpty) return null;
    // Après une inscription, on envoie le profil complet même si le backend a
    // déjà prérempli certains champs.
    if (force) return value;
    if (current.trim() == value) return null;
    if (current.trim().isNotEmpty) return null;
    return value;
  }

  /// Complète les champs vides de [primary] avec [fallback].
  AppUser _withFallbacks(AppUser primary, AppUser fallback) {
    return primary.copyWith(
      uid: primary.uid.trim().isEmpty ? fallback.uid : primary.uid,
      firstName: primary.firstName.trim().isEmpty
          ? fallback.firstName
          : primary.firstName.trim(),
      lastName: primary.lastName.trim().isEmpty
          ? fallback.lastName
          : primary.lastName.trim(),
      username: primary.username.trim().isEmpty
          ? fallback.username
          : primary.username.trim(),
      email: primary.email.trim().isEmpty
          ? fallback.email
          : primary.email.trim(),
    );
  }

  String _messageFor(Object error) {
    if (error is AuthException) return error.message;
    if (error is ApiException) return error.message;
    return 'Une erreur est survenue. Réessayez.';
  }
}
