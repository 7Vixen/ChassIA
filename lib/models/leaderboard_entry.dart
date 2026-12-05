import 'json_utils.dart';

/// Ligne de classement (`GET /leaderboard`, `GET /friends` ou Firestore).
class LeaderboardEntry {
  const LeaderboardEntry({
    this.uid = '',
    this.username = '',
    this.fullName = '',
    this.totalPoints = 0,
    this.rank = 0,
    this.isMe = false,
  });

  final String uid;
  final String username;
  final String fullName;
  final int totalPoints;
  final int rank;
  final bool isMe;

  String get displayName {
    if (fullName.isNotEmpty) return fullName;
    if (username.isNotEmpty) return username;
    return 'Joueur';
  }

  String get initials {
    final List<String> parts = displayName
        .trim()
        .split(RegExp(r'\s+'))
        .where((String part) => part.isNotEmpty)
        .toList();
    if (parts.isEmpty) return '?';
    if (parts.length == 1) {
      return parts.first.substring(0, 1).toUpperCase();
    }
    return '${parts.first.substring(0, 1)}${parts.last.substring(0, 1)}'
        .toUpperCase();
  }

  factory LeaderboardEntry.fromJson(Map<String, dynamic> json) {
    return LeaderboardEntry(
      uid: asString(pick(json, const ['uid', 'id'])),
      username: asString(json['username']),
      fullName: asString(pick(json, const ['fullName', 'full_name'])),
      totalPoints: asInt(pick(json, const ['totalPoints', 'total_points'])),
      rank: asInt(json['rank']),
      isMe: asBool(pick(json, const ['isMe', 'is_me'])),
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'uid': uid,
      'username': username,
      'full_name': fullName,
      'total_points': totalPoints,
      'rank': rank,
      'is_me': isMe,
    };
  }
}
