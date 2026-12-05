import 'json_utils.dart';

/// Objet cible tiré par le backend pour une session.
class GameTarget {
  const GameTarget({
    required this.label,
    this.displayName = '',
    this.difficulty = 'easy',
    this.basePoints = 10,
    this.potentialPoints = 10,
  });

  /// Libellé exact de la classe du modèle (source de vérité).
  final String label;

  /// Nom français affiché à l'utilisateur.
  final String displayName;

  /// `easy`, `medium` ou `hard`.
  final String difficulty;

  final int basePoints;
  final int potentialPoints;

  String get name => displayName.isNotEmpty ? displayName : label;

  factory GameTarget.fromJson(Map<String, dynamic> json) {
    return GameTarget(
      label: asString(json['label']),
      displayName: asString(pick(json, const ['displayName', 'display_name'])),
      difficulty: asString(json['difficulty'], fallback: 'easy'),
      basePoints: asInt(
        pick(json, const ['basePoints', 'base_points']),
        fallback: 10,
      ),
      potentialPoints: asInt(
        pick(json, const ['potentialPoints', 'potential_points']),
        fallback: 10,
      ),
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'label': label,
      'display_name': displayName,
      'difficulty': difficulty,
      'base_points': basePoints,
      'potential_points': potentialPoints,
    };
  }
}
