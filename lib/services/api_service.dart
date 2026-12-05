import 'dart:typed_data';

import '../models/app_user.dart';
import '../models/game.dart';
import '../models/game_category.dart';
import '../models/game_result.dart';
import '../models/game_session.dart';
import '../models/history_entry.dart';
import '../models/leaderboard_entry.dart';
import '../models/model_info.dart';
import '../models/prediction.dart';
import '../models/validation_result.dart';

/// Erreur d'API avec un message prêt à afficher (français).
class ApiException implements Exception {
  const ApiException(this.message, {this.statusCode});

  final String message;
  final int? statusCode;

  @override
  String toString() => message;
}

/// Contrat du backend FastAPI. Les providers dépendent de cette interface,
/// jamais de Dio directement.
abstract class ApiService {
  Future<List<Game>> getGames();

  Future<List<GameCategory>> getCategories();

  Future<ModelInfo> getModelInfo();

  Future<GameSession> startSession(String gameId, String categoryId);

  Future<GameSession> skipTarget(String gameId, String sessionId);

  Future<List<Prediction>> classify(Uint8List imageBytes);

  Future<ValidationResult> validate(String sessionId, Uint8List imageBytes);

  Future<GameResult> submitResult(String sessionId);

  Future<AppUser> getMe();

  Future<AppUser> updateProfile({
    String? firstName,
    String? lastName,
    String? username,
    String? email,
  });

  Future<List<HistoryEntry>> getHistory({int limit = 50});

  Future<List<LeaderboardEntry>> getLeaderboard({
    String scope = 'global',
    int limit = 50,
  });

  Future<List<LeaderboardEntry>> getFriends();

  Future<void> addFriend(String code);
}
