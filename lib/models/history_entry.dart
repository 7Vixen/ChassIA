import 'json_utils.dart';

/// Entrée d'historique (`GET /users/me/history`).
class HistoryEntry {
  const HistoryEntry({
    this.id = '',
    this.gameId = '',
    this.gameName = '',
    this.categoryId = '',
    this.targetLabel = '',
    this.targetDisplayName = '',
    this.attempts = 0,
    this.timeTakenSeconds = 0,
    this.score = 0,
    this.success = false,
    this.playedAt,
  });

  final String id;
  final String gameId;
  final String gameName;
  final String categoryId;
  final String targetLabel;
  final String targetDisplayName;
  final int attempts;
  final double timeTakenSeconds;
  final int score;
  final bool success;
  final DateTime? playedAt;

  String get targetName =>
      targetDisplayName.isNotEmpty ? targetDisplayName : targetLabel;

  factory HistoryEntry.fromJson(Map<String, dynamic> json) {
    return HistoryEntry(
      id: asString(pick(json, const ['id', 'sessionId', 'session_id'])),
      gameId: asString(pick(json, const ['gameId', 'game_id'])),
      gameName: asString(pick(json, const ['gameName', 'game_name'])),
      categoryId: asString(pick(json, const ['categoryId', 'category_id'])),
      targetLabel: asString(pick(json, const ['targetLabel', 'target_label'])),
      targetDisplayName: asString(
        pick(json, const ['targetDisplayName', 'target_display_name']),
      ),
      attempts: asInt(json['attempts']),
      timeTakenSeconds: asDouble(
        pick(json, const ['timeTakenSeconds', 'time_taken_seconds']),
      ),
      score: asInt(json['score']),
      success: asBool(json['success']),
      playedAt: asDate(pick(json, const ['playedAt', 'played_at'])),
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'id': id,
      'game_id': gameId,
      'game_name': gameName,
      'category_id': categoryId,
      'target_label': targetLabel,
      'target_display_name': targetDisplayName,
      'attempts': attempts,
      'time_taken_seconds': timeTakenSeconds,
      'score': score,
      'success': success,
      'played_at': playedAt?.toIso8601String(),
    };
  }
}
