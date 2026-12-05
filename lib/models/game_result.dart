import 'json_utils.dart';

/// Réponse de `POST /results` : partie enregistrée et score cumulé.
class GameResult {
  const GameResult({
    this.recorded = false,
    this.score = 0,
    this.totalPoints = 0,
    this.rank = 0,
    this.success = false,
  });

  final bool recorded;
  final int score;
  final int totalPoints;
  final int rank;
  final bool success;

  factory GameResult.fromJson(Map<String, dynamic> json) {
    return GameResult(
      recorded: asBool(json['recorded']),
      score: asInt(json['score']),
      totalPoints: asInt(pick(json, const ['totalPoints', 'total_points'])),
      rank: asInt(json['rank']),
      success: asBool(json['success']),
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'recorded': recorded,
      'score': score,
      'total_points': totalPoints,
      'rank': rank,
      'success': success,
    };
  }
}
