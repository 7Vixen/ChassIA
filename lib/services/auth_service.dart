/// Identité minimale issue de l'authentification.
class AuthIdentity {
  const AuthIdentity({
    required this.uid,
    this.email = '',
    this.firstName = '',
    this.lastName = '',
    this.username = '',
  });

  final String uid;
  final String email;
  final String firstName;
  final String lastName;
  final String username;

  String get displayName {
    final String name = <String>[
      firstName,
      lastName,
    ].where((String part) => part.trim().isNotEmpty).join(' ').trim();
    if (name.isNotEmpty) return name;
    if (username.isNotEmpty) return username;
    return email.isNotEmpty ? email.split('@').first : 'Joueur';
  }
}

/// Erreur d'authentification avec un message utilisateur en français.
class AuthException implements Exception {
  const AuthException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Contrat commun à l'authentification démo et Firebase.
abstract class AuthService {
  Future<void> initialize();

  String? get currentUid;

  Stream<String?> get authStateChanges;

  /// En-têtes à injecter dans chaque requête HTTP.
  Future<Map<String, String>> authHeaders();

  Future<AuthIdentity> signIn({
    required String email,
    required String password,
  });

  Future<AuthIdentity> signUp({
    required String firstName,
    required String lastName,
    required String username,
    required String email,
    required String password,
  });

  Future<void> sendPasswordReset(String email);

  Future<void> signOut();

  /// Restaure la session existante (auto-login).
  Future<AuthIdentity?> restore();
}
