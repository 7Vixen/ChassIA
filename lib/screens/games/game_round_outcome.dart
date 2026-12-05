import '../../models/game.dart';
import '../../models/game_category.dart';
import '../../models/game_session.dart';
import '../../models/game_target.dart';
import '../../models/prediction.dart';
import '../../models/round_outcome.dart';
import '../../models/validation_result.dart';

/// Construit le bilan d'une manche perdue (abandon ou temps écoulé).
RoundOutcome failureOutcomeFromSession({
  required Game game,
  required GameCategory category,
  required GameSession session,
  required Duration remaining,
  required String message,
}) {
  final Duration elapsed =
      Duration(seconds: session.timeLimitSeconds) - remaining;
  return RoundOutcome(
    game: game,
    category: category,
    target: session.target,
    success: false,
    score: 0,
    basePoints: 0,
    speedBonus: 0,
    skipPenalty: 0,
    attempts: session.attempts,
    timeTaken: elapsed.isNegative ? Duration.zero : elapsed,
    predictions: const <Prediction>[],
    message: message,
  );
}

/// Convertit la réponse de validation du serveur en bilan de manche.
RoundOutcome outcomeFromValidation({
  required Game game,
  required GameCategory category,
  required ValidationResult validation,
  required GameTarget fallbackTarget,
}) {
  return RoundOutcome(
    game: game,
    category: category,
    target: validation.target ?? fallbackTarget,
    success: validation.success,
    score: validation.pointsAwarded,
    basePoints: validation.basePoints,
    speedBonus: validation.speedBonus,
    skipPenalty: validation.skipPenalty,
    attempts: validation.attempts,
    timeTaken: validation.timeTaken,
    predictions: validation.predictions,
    message: validation.message,
  );
}
