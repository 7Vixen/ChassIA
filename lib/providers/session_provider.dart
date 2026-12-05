import 'dart:async';

import 'package:flutter/foundation.dart';

import '../models/game.dart';
import '../models/game_category.dart';
import '../models/game_result.dart';
import '../models/game_session.dart';
import '../models/prediction.dart';
import '../models/round_outcome.dart';
import '../models/validation_result.dart';
import '../services/api_service.dart';
import '../services/audio_service.dart';

/// Déroulé d'une manche : démarrage, changement de cible, validation,
/// enregistrement du résultat.
///
/// Le chrono affiché est purement informatif : le backend vérifie le temps
/// réel et calcule les points.
class SessionProvider extends ChangeNotifier {
  SessionProvider({required this.apiService, required this.audioService});

  final ApiService apiService;
  final AudioService audioService;

  GameSession? _session;
  Game? _game;
  GameCategory? _category;
  bool _isStarting = false;
  bool _isValidating = false;
  String? _error;
  int _attempts = 0;
  int _skipsRemaining = 0;
  Duration _remaining = Duration.zero;
  ValidationResult? _lastValidation;
  RoundOutcome? _outcome;
  GameResult? _result;
  Timer? _timer;
  bool _disposed = false;

  GameSession? get session => _session;
  Game? get game => _game;
  GameCategory? get category => _category;
  bool get isStarting => _isStarting;
  bool get isValidating => _isValidating;
  String? get error => _error;
  int get attempts => _attempts;
  int get skipsRemaining => _skipsRemaining;
  Duration get remaining => _remaining;
  ValidationResult? get lastValidation => _lastValidation;
  RoundOutcome? get outcome => _outcome;
  GameResult? get result => _result;
  bool get isActive => _session != null && _outcome == null;
  bool get isExpired => _remaining == Duration.zero && _session != null;

  Future<bool> start(Game game, GameCategory category) async {
    _game = game;
    _category = category;
    _isStarting = true;
    _error = null;
    _outcome = null;
    _lastValidation = null;
    _result = null;
    _stopTimer();
    notifyListeners();

    try {
      final GameSession session = await apiService.startSession(
        game.id,
        category.id,
      );
      _session = session;
      _attempts = session.attempts;
      _skipsRemaining = session.skipsRemaining;
      _remaining = session.remaining;
      _startTimer();
      return true;
    } on ApiException catch (error) {
      _error = error.message;
      return false;
    } catch (_) {
      _error = 'Impossible de démarrer la partie.';
      return false;
    } finally {
      _isStarting = false;
      notifyListeners();
    }
  }

  Future<bool> skip() async {
    final GameSession? session = _session;
    if (session == null || _skipsRemaining <= 0) return false;

    _error = null;
    notifyListeners();

    try {
      final GameSession updated = await apiService.skipTarget(
        session.gameId,
        session.sessionId,
      );
      _session = updated;
      _attempts = updated.attempts;
      _skipsRemaining = updated.skipsRemaining;
      _remaining = updated.remaining;
      _startTimer();
      return true;
    } on ApiException catch (error) {
      _error = error.message;
      return false;
    } catch (_) {
      _error = 'Changement d’objet impossible.';
      return false;
    } finally {
      notifyListeners();
    }
  }

  Future<ValidationResult?> validate(Uint8List jpegBytes) async {
    final GameSession? session = _session;
    if (session == null) {
      _error = 'Aucune partie en cours.';
      notifyListeners();
      return null;
    }

    _isValidating = true;
    _error = null;
    notifyListeners();

    try {
      final ValidationResult validation = await apiService.validate(
        session.sessionId,
        jpegBytes,
      );
      _lastValidation = validation;
      _attempts = validation.attempts;
      _session = session.copyWith(
        attempts: validation.attempts,
        expiresAt: validation.expiresAt ?? session.expiresAt,
      );

      if (validation.success) {
        await audioService.playSuccess();
        await _recordResult(session.sessionId);
        _outcome = _buildOutcome(validation, session);
      } else {
        await audioService.playError();
      }
      return validation;
    } on ApiException catch (error) {
      _error = error.message;
      return null;
    } catch (_) {
      _error = 'Validation impossible. Réessayez.';
      return null;
    } finally {
      _isValidating = false;
      notifyListeners();
    }
  }

  Future<GameResult?> submitResult() async {
    final GameSession? session = _session;
    if (session == null) return null;

    try {
      final GameResult result = await apiService.submitResult(
        session.sessionId,
      );
      _result = result;
      notifyListeners();
      return result;
    } on ApiException catch (error) {
      _error = error.message;
      notifyListeners();
      return null;
    }
  }

  Future<void> giveUp() async {
    _stopTimer();
    _session = null;
    _outcome = null;
    _lastValidation = null;
    _result = null;
    _remaining = Duration.zero;
    _error = null;
    notifyListeners();
  }

  void clear() {
    _stopTimer();
    _session = null;
    _outcome = null;
    _lastValidation = null;
    _result = null;
    _attempts = 0;
    _skipsRemaining = 0;
    _remaining = Duration.zero;
    _error = null;
    notifyListeners();
  }

  Future<void> _recordResult(String sessionId) async {
    try {
      _result = await apiService.submitResult(sessionId);
    } catch (_) {
      // La manche reste réussie côté joueur : l'enregistrement sera retenté
      // par l'écran de résultat via submitResult().
      _result = null;
    }
  }

  RoundOutcome? _buildOutcome(
    ValidationResult validation,
    GameSession session,
  ) {
    final Game? game = _game;
    final GameCategory? category = _category;
    if (game == null || category == null) return null;

    return RoundOutcome(
      game: game,
      category: category,
      target: validation.target ?? session.target,
      success: validation.success,
      score: validation.pointsAwarded,
      basePoints: validation.basePoints,
      speedBonus: validation.speedBonus,
      skipPenalty: validation.skipPenalty,
      attempts: validation.attempts,
      timeTaken: validation.timeTaken,
      predictions: validation.predictions.isNotEmpty
          ? validation.predictions
          : const <Prediction>[],
      message: validation.message,
    );
  }

  void _startTimer() {
    _stopTimer();
    final GameSession? session = _session;
    if (session == null || session.expiresAt == null) return;

    _remaining = session.remaining;
    _timer = Timer.periodic(const Duration(seconds: 1), (Timer timer) {
      if (_disposed) return;
      final Duration left = _session?.remaining ?? Duration.zero;
      _remaining = left;
      if (left == Duration.zero) {
        _stopTimer();
      }
      notifyListeners();
    });
  }

  void _stopTimer() {
    _timer?.cancel();
    _timer = null;
  }

  @override
  void dispose() {
    _disposed = true;
    _stopTimer();
    super.dispose();
  }
}
