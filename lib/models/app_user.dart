import 'json_utils.dart';

/// Profil utilisateur renvoyé par le backend (`/users/me`) ou Firestore.
class AppUser {
  const AppUser({
    this.uid = '',
    this.firstName = '',
    this.lastName = '',
    this.username = '',
    this.email = '',
    this.friendCode = '',
    this.totalPoints = 0,
    this.rank = 0,
    this.createdAt,
  });

  final String uid;
  final String firstName;
  final String lastName;
  final String username;
  final String email;
  final String friendCode;
  final int totalPoints;
  final int rank;
  final DateTime? createdAt;

  bool get hasProfile => firstName.isNotEmpty || username.isNotEmpty;

  String get fullName {
    final String name = <String>[
      firstName,
      lastName,
    ].where((part) => part.trim().isNotEmpty).join(' ').trim();
    if (name.isNotEmpty) return name;
    if (username.isNotEmpty) return username;
    return email.isNotEmpty ? email.split('@').first : 'Joueur';
  }

  String get initials {
    final String source = fullName.trim();
    if (source.isEmpty) return '?';
    final List<String> parts = source
        .split(RegExp(r'\s+'))
        .where((part) => part.isNotEmpty)
        .toList();
    String firstLetter(String value) => value.substring(0, 1).toUpperCase();
    if (parts.length == 1) {
      return firstLetter(parts.first);
    }
    return '${firstLetter(parts.first)}${firstLetter(parts.last)}';
  }

  factory AppUser.fromJson(Map<String, dynamic> json) {
    return AppUser(
      uid: asString(pick(json, const ['uid', 'id'])),
      firstName: asString(pick(json, const ['firstName', 'first_name'])),
      lastName: asString(pick(json, const ['lastName', 'last_name'])),
      username: asString(json['username']),
      email: asString(json['email']),
      friendCode: asString(pick(json, const ['friendCode', 'friend_code'])),
      totalPoints: asInt(pick(json, const ['totalPoints', 'total_points'])),
      rank: asInt(json['rank']),
      createdAt: asDate(pick(json, const ['createdAt', 'created_at'])),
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
      'totalPoints': totalPoints,
      'rank': rank,
      'createdAt': createdAt?.toIso8601String(),
    };
  }

  AppUser copyWith({
    String? uid,
    String? firstName,
    String? lastName,
    String? username,
    String? email,
    String? friendCode,
    int? totalPoints,
    int? rank,
    DateTime? createdAt,
  }) {
    return AppUser(
      uid: uid ?? this.uid,
      firstName: firstName ?? this.firstName,
      lastName: lastName ?? this.lastName,
      username: username ?? this.username,
      email: email ?? this.email,
      friendCode: friendCode ?? this.friendCode,
      totalPoints: totalPoints ?? this.totalPoints,
      rank: rank ?? this.rank,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}
