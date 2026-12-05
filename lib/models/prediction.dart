import 'json_utils.dart';

/// Prédiction du modèle renvoyée par `POST /classify`.
class Prediction {
  const Prediction({
    required this.label,
    this.confidence = 0,
    this.displayName = '',
  });

  /// Libellé exact de la classe du modèle.
  final String label;

  /// Confiance entre 0 et 1.
  final double confidence;

  /// Nom français affiché.
  final String displayName;

  String get name => displayName.isNotEmpty ? displayName : label;

  int get confidencePercent => (confidence * 100).round();

  factory Prediction.fromJson(Map<String, dynamic> json) {
    return Prediction(
      label: asString(json['label']),
      confidence: asDouble(json['confidence']),
      displayName: asString(pick(json, const ['displayName', 'display_name'])),
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'label': label,
      'confidence': confidence,
      'display_name': displayName,
    };
  }
}
