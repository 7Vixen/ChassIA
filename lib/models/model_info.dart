import 'json_utils.dart';

/// Informations sur le modèle IA (`GET /model/info`).
class ModelInfo {
  const ModelInfo({
    this.modelId = '',
    this.name = '',
    this.dataset = '',
    this.classCount = 0,
    this.topK = 3,
    this.confidenceThreshold = 0,
  });

  final String modelId;
  final String name;
  final String dataset;
  final int classCount;
  final int topK;
  final double confidenceThreshold;

  String get displayName => name.isNotEmpty ? name : modelId;

  factory ModelInfo.fromJson(Map<String, dynamic> json) {
    return ModelInfo(
      modelId: asString(pick(json, const ['modelId', 'model_id', 'id'])),
      name: asString(json['name']),
      dataset: asString(json['dataset']),
      classCount: asInt(
        pick(json, const ['classCount', 'class_count', 'num_classes']),
      ),
      topK: asInt(pick(json, const ['topK', 'top_k']), fallback: 3),
      confidenceThreshold: asDouble(
        pick(json, const ['confidenceThreshold', 'confidence_threshold']),
      ),
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'model_id': modelId,
      'name': name,
      'dataset': dataset,
      'num_classes': classCount,
      'top_k': topK,
      'confidence_threshold': confidenceThreshold,
    };
  }
}
