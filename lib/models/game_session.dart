import 'game_target.dart';
import 'json_utils.dart';

/// Session de jeu créée par `POST /games/{id}/start`.
///
/// Le chrono du backend est la référence : `expiresAt` vient du serveur.
class GameSession {
  const GameSession({
    required this.sessionId,
    required this.gameId,
    required this.categoryId,
    required this.target,
    this.startedAt,
    this.expiresAt,
    this.timeLimitSeconds = 90,
    this.skipsRemaining = 0,
    this.attempts = 0,
  });

  final String sessionId;
  final String gameId;
  final String categoryId;
  final GameTarget target;
  final DateTime? startedAt;
  final DateTime? expiresAt;
  final int timeLimitSeconds;
  final int skipsRemaining;
  final int attempts;

  bool get isExpired {
    final DateTime? expiry = expiresAt;
    if (expiry == null) return false;
    return !DateTime.now().toUtc().isBefore(expiry.toUtc());
  }

  Duration get remaining {
    final DateTime? expiry = expiresAt;
    if (expiry == null) return Duration(seconds: timeLimitSeconds);
    final Duration left = expiry.toUtc().difference(DateTime.now().toUtc());
    return left.isNegative ? Duration.zero : left;
  }

  factory GameSession.fromJson(Map<String, dynamic> json) {
    return GameSession(
      sessionId: asString(pick(json, const ['sessionId', 'session_id'])),
      gameId: asString(pick(json, const ['gameId', 'game_id'])),
      categoryId: asString(pick(json, const ['categoryId', 'category_id'])),
      target: GameTarget.fromJson(asMap(json['target'])),
      startedAt: asDate(pick(json, const ['startedAt', 'started_at'])),
      expiresAt: asDate(pick(json, const ['expiresAt', 'expires_at'])),
      timeLimitSeconds: asInt(
        pick(json, const ['timeLimitSeconds', 'time_limit_seconds']),
        fallback: 90,
      ),
      skipsRemaining: asInt(
        pick(json, const ['skipsRemaining', 'skips_remaining']),
      ),
      attempts: asInt(json['attempts']),
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'session_id': sessionId,
      'game_id': gameId,
      'category_id': categoryId,
      'target': target.toJson(),
      'started_at': startedAt?.toIso8601String(),
      'expires_at': expiresAt?.toIso8601String(),
      'time_limit_seconds': timeLimitSeconds,
      'skips_remaining': skipsRemaining,
      'attempts': attempts,
    };
  }

  GameSession copyWith({
    GameTarget? target,
    DateTime? startedAt,
    DateTime? expiresAt,
    int? timeLimitSeconds,
    int? skipsRemaining,
    int? attempts,
  }) {
    return GameSession(
      sessionId: sessionId,
      gameId: gameId,
      categoryId: categoryId,
      target: target ?? this.target,
      startedAt: startedAt ?? this.startedAt,
      expiresAt: expiresAt ?? this.expiresAt,
      timeLimitSeconds: timeLimitSeconds ?? this.timeLimitSeconds,
      skipsRemaining: skipsRemaining ?? this.skipsRemaining,
      attempts: attempts ?? this.attempts,
    );
  }
}
