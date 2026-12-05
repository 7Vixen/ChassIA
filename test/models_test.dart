import 'package:app_flutter_projet/models/app_user.dart';
import 'package:app_flutter_projet/models/game.dart';
import 'package:app_flutter_projet/models/game_category.dart';
import 'package:app_flutter_projet/models/game_session.dart';
import 'package:app_flutter_projet/models/history_entry.dart';
import 'package:app_flutter_projet/models/leaderboard_entry.dart';
import 'package:app_flutter_projet/models/model_info.dart';
import 'package:app_flutter_projet/models/prediction.dart';
import 'package:app_flutter_projet/models/validation_result.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('AppUser', () {
    test('lit les clés snake_case du backend', () {
      final AppUser user = AppUser.fromJson(<String, dynamic>{
        'uid': 'u1',
        'first_name': 'Amina',
        'last_name': 'Benali',
        'username': 'amina',
        'email': 'amina@usthb.dz',
        'friend_code': 'K7M2QX',
        'total_points': 142,
        'rank': 4,
        'created_at': '2026-12-05T13:00:00Z',
      });

      expect(user.uid, 'u1');
      expect(user.fullName, 'Amina Benali');
      expect(user.initials, 'AB');
      expect(user.friendCode, 'K7M2QX');
      expect(user.totalPoints, 142);
      expect(user.rank, 4);
      expect(user.createdAt, isNotNull);
    });

    test('tolère les champs manquants', () {
      final AppUser user = AppUser.fromJson(<String, dynamic>{});
      expect(user.uid, '');
      expect(user.totalPoints, 0);
      expect(user.fullName, 'Joueur');
      expect(user.initials, 'J');
    });
  });

  group('Game', () {
    test('convertit les numériques et les booléens', () {
      final Game game = Game.fromJson(<String, dynamic>{
        'id': 'object_hunt',
        'name': 'Chasse aux objets',
        'time_limit_seconds': 90.0,
        'skips_allowed': 2,
        'skip_penalty': 5,
        'speed_bonus_max_ratio': 0.5,
        'score_multiplier': 1,
        'available': 1,
      });

      expect(game.id, 'object_hunt');
      expect(game.timeLimitSeconds, 90);
      expect(game.timeLimit, const Duration(seconds: 90));
      expect(game.speedBonusMaxRatio, 0.5);
      expect(game.scoreMultiplier, 1.0);
      expect(game.available, isTrue);
    });

    test('applique les valeurs par défaut', () {
      final Game game = Game.fromJson(<String, dynamic>{'id': 'speed_hunt'});
      expect(game.name, 'Jeu');
      expect(game.timeLimitSeconds, 90);
      expect(game.available, isTrue);
    });
  });

  group('GameCategory', () {
    test('lit class_count et points_base', () {
      final GameCategory category = GameCategory.fromJson(<String, dynamic>{
        'id': 'maison',
        'name': 'Maison',
        'icon': 'home',
        'points_base': 10,
        'class_count': 26,
      });

      expect(category.id, 'maison');
      expect(category.icon, 'home');
      expect(category.pointsBase, 10);
      expect(category.classCount, 26);
      expect(category.isMix, isFalse);
    });
  });

  group('GameSession', () {
    test('lit la cible et les dates', () {
      final GameSession session = GameSession.fromJson(<String, dynamic>{
        'session_id': 's1',
        'game_id': 'object_hunt',
        'category_id': 'maison',
        'target': <String, dynamic>{
          'label': 'coffee mug',
          'display_name': 'Mug à café',
          'difficulty': 'easy',
          'base_points': 10,
          'potential_points': 15,
        },
        'started_at': '2026-12-05T13:00:00Z',
        'expires_at': '2026-12-05T13:01:30Z',
        'time_limit_seconds': 90,
        'skips_remaining': 2,
        'attempts': 0,
      });

      expect(session.sessionId, 's1');
      expect(session.target.label, 'coffee mug');
      expect(session.target.name, 'Mug à café');
      expect(session.target.potentialPoints, 15);
      expect(session.skipsRemaining, 2);
      expect(session.expiresAt, isNotNull);
    });
  });

  group('Prediction et ValidationResult', () {
    test('lit une prédiction', () {
      final Prediction prediction = Prediction.fromJson(<String, dynamic>{
        'label': 'coffee mug',
        'confidence': 0.87,
        'display_name': 'Mug à café',
      });
      expect(prediction.label, 'coffee mug');
      expect(prediction.confidence, closeTo(0.87, 0.0001));
      expect(prediction.confidencePercent, 87);
    });

    test('lit une validation réussie', () {
      final ValidationResult result = ValidationResult.fromJson(
        <String, dynamic>{
          'success': true,
          'reason': 'match',
          'predictions': <dynamic>[
            <String, dynamic>{
              'label': 'coffee mug',
              'confidence': 0.87,
              'display_name': 'Mug à café',
            },
          ],
          'attempts': 2,
          'time_taken_seconds': 12.4,
          'points_awarded': 17,
          'base_points': 10,
          'speed_bonus': 7,
          'skip_penalty': 0,
          'session_finished': true,
          'message': 'Bien joué !',
        },
      );

      expect(result.success, isTrue);
      expect(result.attempts, 2);
      expect(result.pointsAwarded, 17);
      expect(result.timeTaken, const Duration(milliseconds: 12400));
      expect(result.predictions, hasLength(1));
      expect(result.sessionFinished, isTrue);
    });
  });

  group('HistoryEntry', () {
    test('lit une entrée et tolère une date absente', () {
      final HistoryEntry entry = HistoryEntry.fromJson(<String, dynamic>{
        'id': 's1',
        'game_id': 'object_hunt',
        'game_name': 'Chasse aux objets',
        'category_id': 'maison',
        'target_label': 'coffee mug',
        'target_display_name': 'Mug à café',
        'attempts': 2,
        'time_taken_seconds': 12.4,
        'score': 17,
        'success': true,
      });

      expect(entry.targetName, 'Mug à café');
      expect(entry.success, isTrue);
      expect(entry.score, 17);
      expect(entry.playedAt, isNull);
    });
  });

  group('LeaderboardEntry et ModelInfo', () {
    test('lit une ligne de classement', () {
      final LeaderboardEntry entry = LeaderboardEntry.fromJson(
        <String, dynamic>{
          'uid': 'u1',
          'username': 'amina',
          'full_name': 'Amina Benali',
          'total_points': 142,
          'rank': 1,
          'is_me': true,
        },
      );

      expect(entry.displayName, 'Amina Benali');
      expect(entry.initials, 'AB');
      expect(entry.totalPoints, 142);
      expect(entry.isMe, isTrue);
    });

    test('lit les informations du modèle', () {
      final ModelInfo info = ModelInfo.fromJson(<String, dynamic>{
        'model_id': 'mobilenetv2-7',
        'name': 'MobileNetV2',
        'dataset': 'ImageNet-1k',
        'num_classes': 1000,
        'top_k': 3,
        'confidence_threshold': 0.15,
      });

      expect(info.modelId, 'mobilenetv2-7');
      expect(info.displayName, 'MobileNetV2');
      expect(info.classCount, 1000);
      expect(info.topK, 3);
      expect(info.confidenceThreshold, closeTo(0.15, 0.0001));
    });
  });
}
