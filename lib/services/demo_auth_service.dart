import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/json_utils.dart';
import 'auth_service.dart';

/// Authentification locale de démonstration.
///
/// Les profils sont stockés dans `SharedPreferences` et le mot de passe est
/// haché SHA-256 avec un sel. **Ce n'est pas Firebase** : ce service existe
/// uniquement pour faire tourner l'app sans `google-services.json`.
class DemoAuthService implements AuthService {
  static const String _accountsKey = 'demo_auth_accounts';
  static const String _sessionKey = 'demo_auth_session';
  static const String _friendCodeAlphabet = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';

  final StreamController<String?> _authController =
      StreamController<String?>.broadcast();
  final Random _random = Random.secure();

  SharedPreferences? _prefs;
  String? _uid;

  @override
  String? get currentUid => _uid;

  @override
  Stream<String?> get authStateChanges => _authController.stream;

  Future<SharedPreferences> get _store async {
    return _prefs ??= await SharedPreferences.getInstance();
  }

  @override
  Future<void> initialize() async {
    final SharedPreferences prefs = await _store;
    final String? storedUid = prefs.getString(_sessionKey);
    if (storedUid == null) return;

    final List<_DemoAccount> accounts = await _loadAccounts(prefs);
    final bool exists = accounts.any(
      (_DemoAccount account) => account.uid == storedUid,
    );
    if (exists) {
      _uid = storedUid;
    } else {
      await prefs.remove(_sessionKey);
    }
  }

  @override
  Future<Map<String, String>> authHeaders() async {
    final String? uid = _uid;
    if (uid == null) return <String, String>{};
    return <String, String>{'X-Dev-User-Id': uid};
  }

  @override
  Future<AuthIdentity> signIn({
    required String email,
    required String password,
  }) async {
    final SharedPreferences prefs = await _store;
    final List<_DemoAccount> accounts = await _loadAccounts(prefs);
    final String normalizedEmail = email.trim().toLowerCase();

    _DemoAccount? match;
    for (final _DemoAccount account in accounts) {
      if (account.email == normalizedEmail) {
        match = account;
        break;
      }
    }

    if (match == null || !match.hasPassword(password)) {
      throw const AuthException('Email ou mot de passe incorrect.');
    }

    _uid = match.uid;
    await prefs.setString(_sessionKey, match.uid);
    _authController.add(match.uid);
    return match.identity;
  }

  @override
  Future<AuthIdentity> signUp({
    required String firstName,
    required String lastName,
    required String username,
    required String email,
    required String password,
  }) async {
    final SharedPreferences prefs = await _store;
    final List<_DemoAccount> accounts = await _loadAccounts(prefs);
    final String normalizedEmail = email.trim().toLowerCase();
    final String normalizedUsername = username.trim().toLowerCase();

    final bool emailTaken = accounts.any(
      (_DemoAccount account) => account.email == normalizedEmail,
    );
    if (emailTaken) {
      throw const AuthException(
        'Un compte existe déjà avec cette adresse email.',
      );
    }

    final bool usernameTaken = accounts.any(
      (_DemoAccount account) =>
          account.username.toLowerCase() == normalizedUsername,
    );
    if (usernameTaken) {
      throw const AuthException('Ce pseudo est déjà utilisé.');
    }

    final String salt = _generateSalt();
    final _DemoAccount account = _DemoAccount(
      uid:
          'demo-${DateTime.now().microsecondsSinceEpoch}-${_random.nextInt(9999)}',
      firstName: firstName.trim(),
      lastName: lastName.trim(),
      username: username.trim(),
      email: normalizedEmail,
      friendCode: _generateFriendCode(accounts),
      salt: salt,
      passwordHash: _hashPassword(password, salt),
      createdAt: DateTime.now().toUtc(),
    );

    accounts.add(account);
    await _saveAccounts(prefs, accounts);

    _uid = account.uid;
    await prefs.setString(_sessionKey, account.uid);
    _authController.add(account.uid);
    return account.identity;
  }

  @override
  Future<void> sendPasswordReset(String email) async {
    // En mode démo, aucun email ne peut être envoyé. On vérifie simplement
    // que le compte existe pour donner un retour cohérent à l'écran.
    final SharedPreferences prefs = await _store;
    final List<_DemoAccount> accounts = await _loadAccounts(prefs);
    final String normalizedEmail = email.trim().toLowerCase();
    final bool exists = accounts.any(
      (_DemoAccount account) => account.email == normalizedEmail,
    );
    if (!exists) {
      throw const AuthException(
        'Aucun compte local ne correspond à cette adresse email.',
      );
    }
  }

  @override
  Future<void> signOut() async {
    final SharedPreferences prefs = await _store;
    await prefs.remove(_sessionKey);
    _uid = null;
    _authController.add(null);
  }

  @override
  Future<AuthIdentity?> restore() async {
    final SharedPreferences prefs = await _store;
    final String? storedUid = _uid ?? prefs.getString(_sessionKey);
    if (storedUid == null) return null;

    final List<_DemoAccount> accounts = await _loadAccounts(prefs);
    for (final _DemoAccount account in accounts) {
      if (account.uid == storedUid) {
        _uid = account.uid;
        return account.identity;
      }
    }
    await prefs.remove(_sessionKey);
    _uid = null;
    return null;
  }

  Future<List<_DemoAccount>> _loadAccounts(SharedPreferences prefs) async {
    final String? raw = prefs.getString(_accountsKey);
    if (raw == null || raw.isEmpty) return <_DemoAccount>[];
    try {
      final dynamic decoded = jsonDecode(raw);
      if (decoded is! List) return <_DemoAccount>[];
      return decoded
          .map((dynamic item) => _DemoAccount.fromJson(asMap(item)))
          .where((_DemoAccount account) => account.uid.isNotEmpty)
          .toList();
    } catch (_) {
      return <_DemoAccount>[];
    }
  }

  Future<void> _saveAccounts(
    SharedPreferences prefs,
    List<_DemoAccount> accounts,
  ) async {
    final String raw = jsonEncode(
      accounts
          .map((_DemoAccount account) => account.toJson())
          .toList(growable: false),
    );
    await prefs.setString(_accountsKey, raw);
  }

  String _generateSalt() {
    final List<int> bytes = List<int>.generate(16, (_) => _random.nextInt(256));
    return bytes
        .map((int byte) => byte.toRadixString(16).padLeft(2, '0'))
        .join();
  }

  String _hashPassword(String password, String salt) {
    return sha256.convert(utf8.encode('$salt::$password')).toString();
  }

  String _generateFriendCode(List<_DemoAccount> accounts) {
    final Set<String> used = accounts
        .map((_DemoAccount account) => account.friendCode)
        .toSet();
    while (true) {
      final String code = List<String>.generate(
        6,
        (_) => _friendCodeAlphabet[_random.nextInt(_friendCodeAlphabet.length)],
      ).join();
      if (!used.contains(code)) return code;
    }
  }
}

/// Compte local persisté en JSON.
class _DemoAccount {
  const _DemoAccount({
    required this.uid,
    required this.firstName,
    required this.lastName,
    required this.username,
    required this.email,
    required this.friendCode,
    required this.salt,
    required this.passwordHash,
    required this.createdAt,
  });

  final String uid;
  final String firstName;
  final String lastName;
  final String username;
  final String email;
  final String friendCode;
  final String salt;
  final String passwordHash;
  final DateTime createdAt;

  bool hasPassword(String password) {
    final String candidate = sha256
        .convert(utf8.encode('$salt::$password'))
        .toString();
    return candidate == passwordHash;
  }

  AuthIdentity get identity => AuthIdentity(
    uid: uid,
    email: email,
    firstName: firstName,
    lastName: lastName,
    username: username,
  );

  factory _DemoAccount.fromJson(Map<String, dynamic> json) {
    return _DemoAccount(
      uid: asString(json['uid']),
      firstName: asString(pick(json, const ['firstName', 'first_name'])),
      lastName: asString(pick(json, const ['lastName', 'last_name'])),
      username: asString(json['username']),
      email: asString(json['email']),
      friendCode: asString(pick(json, const ['friendCode', 'friend_code'])),
      salt: asString(json['salt']),
      passwordHash: asString(
        pick(json, const ['passwordHash', 'password_hash']),
      ),
      createdAt:
          asDate(pick(json, const ['createdAt', 'created_at'])) ??
          DateTime.now().toUtc(),
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'uid': uid,
      'firstName': firstName,
      'lastName': lastName,
      'username': username,
      'email': email,
      'friendCode': friendCode,
      'salt': salt,
      'passwordHash': passwordHash,
      'createdAt': createdAt.toIso8601String(),
    };
  }
}
