import 'json_utils.dart';

/// Catégorie de jeu (`GET /categories`). Toutes les catégories viennent du
/// backend : aucune liste n'est codée en dur dans Flutter.
class GameCategory {
  const GameCategory({
    required this.id,
    this.name = '',
    this.icon = 'category',
    this.pointsBase = 10,
    this.classCount = 0,
  });

  final String id;
  final String name;
  final String icon;
  final int pointsBase;
  final int classCount;

  bool get isMix => id == 'mix';

  factory GameCategory.fromJson(Map<String, dynamic> json) {
    return GameCategory(
      id: asString(json['id']),
      name: asString(json['name'], fallback: 'Catégorie'),
      icon: asString(json['icon'], fallback: 'category'),
      pointsBase: asInt(
        pick(json, const ['pointsBase', 'points_base']),
        fallback: 10,
      ),
      classCount: asInt(pick(json, const ['classCount', 'class_count'])),
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'id': id,
      'name': name,
      'icon': icon,
      'points_base': pointsBase,
      'class_count': classCount,
    };
  }
}
