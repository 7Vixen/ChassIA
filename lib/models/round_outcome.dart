import 'game.dart';
import 'game_category.dart';
import 'game_target.dart';
import 'prediction.dart';

/// Bilan complet d'une manche, construit par [SessionProvider] à partir de la
/// validation du backend, puis affiché par l'écran de résultat.
class RoundOutcome {
  const RoundOutcome({
    required this.game,
    required this.category,
    required this.target,
    required this.success,
    required this.score,
    required this.basePoints,
    required this.speedBonus,
    required this.skipPenalty,
    required this.attempts,
    required this.timeTaken,
    this.predictions = const <Prediction>[],
    this.message = '',
  });

  final Game game;
  final GameCategory category;
  final GameTarget target;
  final bool success;
  final int score;
  final int basePoints;
  final int speedBonus;
  final int skipPenalty;
  final int attempts;
  final Duration timeTaken;
  final List<Prediction> predictions;
  final String message;
}
