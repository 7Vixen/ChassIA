import 'json_utils.dart';

/// Jeu proposé par le backend (`GET /games`).
class Game {
  const Game({
    required this.id,
    this.name = '',
    this.description = '',
    this.icon = 'camera',
    this.timeLimitSeconds = 90,
    this.skipsAllowed = 2,
    this.skipPenalty = 5,
    this.speedBonusMaxRatio = 0.5,
    this.scoreMultiplier = 1.0,
    this.available = true,
  });

  final String id;
  final String name;
  final String description;
  final String icon;
  final int timeLimitSeconds;
  final int skipsAllowed;
  final int skipPenalty;
  final double speedBonusMaxRatio;
  final double scoreMultiplier;
  final bool available;

  Duration get timeLimit => Duration(seconds: timeLimitSeconds);

  factory Game.fromJson(Map<String, dynamic> json) {
    return Game(
      id: asString(json['id']),
      name: asString(json['name'], fallback: 'Jeu'),
      description: asString(json['description']),
      icon: asString(json['icon'], fallback: 'camera'),
      timeLimitSeconds: asInt(
        pick(json, const ['timeLimitSeconds', 'time_limit_seconds']),
        fallback: 90,
      ),
      skipsAllowed: asInt(
        pick(json, const ['skipsAllowed', 'skips_allowed']),
        fallback: 2,
      ),
      skipPenalty: asInt(
        pick(json, const ['skipPenalty', 'skip_penalty']),
        fallback: 5,
      ),
      speedBonusMaxRatio: asDouble(
        pick(json, const ['speedBonusMaxRatio', 'speed_bonus_max_ratio']),
        fallback: 0.5,
      ),
      scoreMultiplier: asDouble(
        pick(json, const ['scoreMultiplier', 'score_multiplier']),
        fallback: 1,
      ),
      available: asBool(json['available'], fallback: true),
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'id': id,
      'name': name,
      'description': description,
      'icon': icon,
      'time_limit_seconds': timeLimitSeconds,
      'skips_allowed': skipsAllowed,
      'skip_penalty': skipPenalty,
      'speed_bonus_max_ratio': speedBonusMaxRatio,
      'score_multiplier': scoreMultiplier,
      'available': available,
    };
  }
}
