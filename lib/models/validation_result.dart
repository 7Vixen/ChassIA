import 'game_target.dart';
import 'json_utils.dart';
import 'prediction.dart';

/// Résultat de `POST /validate` : le backend est la seule source de vérité
/// pour le succès et les points.
class ValidationResult {
  const ValidationResult({
    this.success = false,
    this.reason = '',
    this.target,
    this.predictions = const <Prediction>[],
    this.attempts = 0,
    this.timeTakenSeconds = 0,
    this.pointsAwarded = 0,
    this.basePoints = 0,
    this.speedBonus = 0,
    this.skipPenalty = 0,
    this.sessionFinished = false,
    this.expiresAt,
    this.message = '',
  });

  final bool success;
  final String reason;
  final GameTarget? target;
  final List<Prediction> predictions;
  final int attempts;
  final double timeTakenSeconds;
  final int pointsAwarded;
  final int basePoints;
  final int speedBonus;
  final int skipPenalty;
  final bool sessionFinished;
  final DateTime? expiresAt;
  final String message;

  Duration get timeTaken =>
      Duration(milliseconds: (timeTakenSeconds * 1000).round());

  factory ValidationResult.fromJson(Map<String, dynamic> json) {
    final Map<String, dynamic> targetJson = asMap(json['target']);
    final List<dynamic> rawPredictions = asList(json['predictions']);

    return ValidationResult(
      success: asBool(json['success']),
      reason: asString(json['reason']),
      target: targetJson.isEmpty ? null : GameTarget.fromJson(targetJson),
      predictions: rawPredictions
          .map((dynamic item) => Prediction.fromJson(asMap(item)))
          .toList(growable: false),
      attempts: asInt(json['attempts']),
      timeTakenSeconds: asDouble(
        pick(json, const ['timeTakenSeconds', 'time_taken_seconds']),
      ),
      pointsAwarded: asInt(
        pick(json, const ['pointsAwarded', 'points_awarded']),
      ),
      basePoints: asInt(pick(json, const ['basePoints', 'base_points'])),
      speedBonus: asInt(pick(json, const ['speedBonus', 'speed_bonus'])),
      skipPenalty: asInt(pick(json, const ['skipPenalty', 'skip_penalty'])),
      sessionFinished: asBool(
        pick(json, const ['sessionFinished', 'session_finished']),
      ),
      expiresAt: asDate(pick(json, const ['expiresAt', 'expires_at'])),
      message: asString(json['message']),
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'success': success,
      'reason': reason,
      'target': target?.toJson(),
      'predictions': predictions
          .map((Prediction prediction) => prediction.toJson())
          .toList(growable: false),
      'attempts': attempts,
      'time_taken_seconds': timeTakenSeconds,
      'points_awarded': pointsAwarded,
      'base_points': basePoints,
      'speed_bonus': speedBonus,
      'skip_penalty': skipPenalty,
      'session_finished': sessionFinished,
      'expires_at': expiresAt?.toIso8601String(),
      'message': message,
    };
  }
}
