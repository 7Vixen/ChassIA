import 'dart:typed_data';

import 'package:dio/dio.dart';

import '../core/config/app_config.dart';
import '../models/app_user.dart';
import '../models/game.dart';
import '../models/game_category.dart';
import '../models/game_result.dart';
import '../models/game_session.dart';
import '../models/history_entry.dart';
import '../models/json_utils.dart';
import '../models/leaderboard_entry.dart';
import '../models/model_info.dart';
import '../models/prediction.dart';
import '../models/validation_result.dart';
import 'api_service.dart';
import 'auth_service.dart';

/// Implémentation HTTP du backend avec Dio.
class HttpApiService implements ApiService {
  HttpApiService({required this.authService, Dio? dio, String? baseUrl})
    : _dio = dio ?? Dio() {
    _dio.options
      ..baseUrl = baseUrl ?? AppConfig.apiBaseUrl
      ..connectTimeout = AppConfig.connectTimeout
      ..receiveTimeout = AppConfig.receiveTimeout
      ..sendTimeout = AppConfig.sendTimeout
      ..responseType = ResponseType.json
      ..headers = <String, dynamic>{'Accept': 'application/json'};

    _dio.interceptors.add(
      InterceptorsWrapper(
        onRequest:
            (RequestOptions options, RequestInterceptorHandler handler) async {
              try {
                final Map<String, String> headers = await authService
                    .authHeaders();
                options.headers.addAll(headers);
              } catch (_) {
                // Une requête sans en-tête partira en anonyme : le backend
                // renverra 401 et l'erreur sera traduite dans _mapException.
              }
              handler.next(options);
            },
      ),
    );
  }

  final Dio _dio;

  /// Service d'authentification utilisé par l'intercepteur.
  final AuthService authService;

  @override
  Future<List<Game>> getGames() {
    return _request<List<Game>>(() async {
      final Response<dynamic> response = await _dio.get<dynamic>('/games');
      final Map<String, dynamic> body = _body(response);
      return asList(body['games'])
          .map((dynamic item) => Game.fromJson(asMap(item)))
          .toList(growable: false);
    });
  }

  @override
  Future<List<GameCategory>> getCategories() {
    return _request<List<GameCategory>>(() async {
      final Response<dynamic> response = await _dio.get<dynamic>('/categories');
      final Map<String, dynamic> body = _body(response);
      return asList(body['categories'])
          .map((dynamic item) => GameCategory.fromJson(asMap(item)))
          .toList(growable: false);
    });
  }

  @override
  Future<ModelInfo> getModelInfo() {
    return _request<ModelInfo>(() async {
      final Response<dynamic> response = await _dio.get<dynamic>('/model/info');
      return ModelInfo.fromJson(_body(response));
    });
  }

  @override
  Future<GameSession> startSession(String gameId, String categoryId) {
    return _request<GameSession>(() async {
      final Response<dynamic> response = await _dio.post<dynamic>(
        '/games/$gameId/start',
        data: <String, dynamic>{'category_id': categoryId},
      );
      return GameSession.fromJson(_body(response));
    });
  }

  @override
  Future<GameSession> skipTarget(String gameId, String sessionId) {
    return _request<GameSession>(() async {
      final Response<dynamic> response = await _dio.post<dynamic>(
        '/games/$gameId/skip',
        data: <String, dynamic>{'session_id': sessionId},
      );
      return GameSession.fromJson(_body(response));
    });
  }

  @override
  Future<List<Prediction>> classify(Uint8List imageBytes) {
    return _request<List<Prediction>>(() async {
      final Response<dynamic> response = await _dio.post<dynamic>(
        '/classify',
        data: await _imageForm(imageBytes),
      );
      final Map<String, dynamic> body = _body(response);
      return asList(body['predictions'])
          .map((dynamic item) => Prediction.fromJson(asMap(item)))
          .toList(growable: false);
    });
  }

  @override
  Future<ValidationResult> validate(String sessionId, Uint8List imageBytes) {
    return _request<ValidationResult>(() async {
      final Response<dynamic> response = await _dio.post<dynamic>(
        '/validate',
        data: await _imageForm(imageBytes, sessionId: sessionId),
      );
      return ValidationResult.fromJson(_body(response));
    });
  }

  @override
  Future<GameResult> submitResult(String sessionId) {
    return _request<GameResult>(() async {
      final Response<dynamic> response = await _dio.post<dynamic>(
        '/results',
        data: <String, dynamic>{'session_id': sessionId},
      );
      return GameResult.fromJson(_body(response));
    });
  }

  @override
  Future<AppUser> getMe() {
    return _request<AppUser>(() async {
      final Response<dynamic> response = await _dio.get<dynamic>('/users/me');
      return AppUser.fromJson(_body(response));
    });
  }

  @override
  Future<AppUser> updateProfile({
    String? firstName,
    String? lastName,
    String? username,
    String? email,
  }) {
    return _request<AppUser>(() async {
      final Map<String, dynamic> data = <String, dynamic>{};

      // Une chaîne vide ne doit jamais écraser une valeur existante côté
      // serveur : on n'envoie que les champs réellement renseignés.
      void addField(String key, String? value) {
        final String trimmed = value?.trim() ?? '';
        if (trimmed.isNotEmpty) {
          data[key] = trimmed;
        }
      }

      addField('first_name', firstName);
      addField('last_name', lastName);
      addField('username', username);
      addField('email', email);

      final Response<dynamic> response = await _dio.put<dynamic>(
        '/users/me',
        data: data,
      );
      return AppUser.fromJson(_body(response));
    });
  }

  @override
  Future<List<HistoryEntry>> getHistory({int limit = 50}) {
    return _request<List<HistoryEntry>>(() async {
      final Response<dynamic> response = await _dio.get<dynamic>(
        '/users/me/history',
        queryParameters: <String, dynamic>{'limit': limit},
      );
      final Map<String, dynamic> body = _body(response);
      return asList(body['entries'])
          .map((dynamic item) => HistoryEntry.fromJson(asMap(item)))
          .toList(growable: false);
    });
  }

  @override
  Future<List<LeaderboardEntry>> getLeaderboard({
    String scope = 'global',
    int limit = 50,
  }) {
    return _request<List<LeaderboardEntry>>(() async {
      final Response<dynamic> response = await _dio.get<dynamic>(
        '/leaderboard',
        queryParameters: <String, dynamic>{'scope': scope, 'limit': limit},
      );
      final Map<String, dynamic> body = _body(response);
      return asList(body['entries'])
          .map((dynamic item) => LeaderboardEntry.fromJson(asMap(item)))
          .toList(growable: false);
    });
  }

  @override
  Future<List<LeaderboardEntry>> getFriends() {
    return _request<List<LeaderboardEntry>>(() async {
      final Response<dynamic> response = await _dio.get<dynamic>('/friends');
      final Map<String, dynamic> body = _body(response);
      final dynamic raw =
          body['friends'] ?? body['entries'] ?? body['leaderboard'];
      return asList(raw)
          .map((dynamic item) => LeaderboardEntry.fromJson(asMap(item)))
          .toList(growable: false);
    });
  }

  @override
  Future<void> addFriend(String code) {
    return _request<void>(() async {
      await _dio.post<dynamic>(
        '/friends/add',
        data: <String, dynamic>{'friend_code': code.trim()},
      );
    });
  }

  Future<FormData> _imageForm(Uint8List bytes, {String? sessionId}) async {
    final Map<String, dynamic> fields = <String, dynamic>{};
    if (sessionId != null) {
      fields['session_id'] = sessionId;
    }
    fields['file'] = MultipartFile.fromBytes(bytes, filename: 'capture.jpg');
    return FormData.fromMap(fields);
  }

  Map<String, dynamic> _body(Response<dynamic> response) {
    final dynamic data = response.data;
    if (data is Map<String, dynamic>) return data;
    if (data is Map) return Map<String, dynamic>.from(data);
    return <String, dynamic>{};
  }

  Future<T> _request<T>(Future<T> Function() action) async {
    try {
      return await action();
    } on DioException catch (error) {
      throw _mapException(error);
    } on ApiException {
      rethrow;
    } catch (_) {
      throw const ApiException('Une erreur inattendue est survenue.');
    }
  }

  ApiException _mapException(DioException error) {
    switch (error.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
      case DioExceptionType.transformTimeout:
        return const ApiException(
          'Délai dépassé. Vérifiez votre connexion puis réessayez.',
        );
      case DioExceptionType.connectionError:
        return const ApiException(
          'Impossible de joindre le serveur. Vérifiez qu’il est démarré.',
        );
      case DioExceptionType.badCertificate:
        return const ApiException('Certificat du serveur invalide.');
      case DioExceptionType.cancel:
        return const ApiException('Requête annulée.');
      case DioExceptionType.badResponse:
        return _mapBadResponse(error);
      case DioExceptionType.unknown:
        return const ApiException(
          'Erreur réseau. Vérifiez votre connexion puis réessayez.',
        );
    }
  }

  ApiException _mapBadResponse(DioException error) {
    final int? statusCode = error.response?.statusCode;
    final dynamic data = error.response?.data;

    if (data is Map) {
      final dynamic detail = data['detail'];
      if (detail is String && detail.trim().isNotEmpty) {
        return ApiException(detail, statusCode: statusCode);
      }
      if (detail is List && detail.isNotEmpty) {
        final dynamic first = detail.first;
        if (first is Map && first['msg'] is String) {
          return ApiException(first['msg'] as String, statusCode: statusCode);
        }
      }
    }

    switch (statusCode) {
      case 400:
        return ApiException('Requête invalide.', statusCode: statusCode);
      case 401:
        return ApiException(
          'Session expirée. Reconnectez-vous.',
          statusCode: statusCode,
        );
      case 403:
        return ApiException('Accès refusé.', statusCode: statusCode);
      case 404:
        return ApiException('Ressource introuvable.', statusCode: statusCode);
      case 409:
        return ApiException(
          'Cette action est déjà en cours ou a déjà été effectuée.',
          statusCode: statusCode,
        );
      case 422:
        return ApiException(
          'Données invalides. Vérifiez votre saisie.',
          statusCode: statusCode,
        );
      case 429:
        return ApiException(
          'Trop de requêtes. Patientez un instant.',
          statusCode: statusCode,
        );
      default:
        if (statusCode != null && statusCode >= 500) {
          return ApiException(
            'Le serveur a rencontré une erreur. Réessayez plus tard.',
            statusCode: statusCode,
          );
        }
        return ApiException(
          'Erreur serveur inattendue.',
          statusCode: statusCode,
        );
    }
  }
}
