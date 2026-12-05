import 'package:flutter/foundation.dart';

import '../models/daily_score.dart';
import '../models/history_entry.dart';
import '../services/api_service.dart';

/// Historique des parties et statistiques personnelles.
class HistoryProvider extends ChangeNotifier {
  HistoryProvider({required this.apiService});

  final ApiService apiService;

  List<HistoryEntry> _entries = const <HistoryEntry>[];
  bool _isLoading = false;
  String? _error;
  int _requestId = 0;

  List<HistoryEntry> get entries => _entries;
  bool get isLoading => _isLoading;
  String? get error => _error;
  bool get isEmpty => _entries.isEmpty;

  int get gamesPlayed => _entries.length;
  int get successes =>
      _entries.where((HistoryEntry entry) => entry.success).length;
  double get successRate => _entries.isEmpty ? 0 : successes / _entries.length;

  Future<void> load({bool force = false}) async {
    if (_isLoading) return;
    if (!force && _entries.isNotEmpty) return;

    final int requestId = ++_requestId;
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final List<HistoryEntry> entries = await apiService.getHistory();
      if (requestId != _requestId) return;
      _entries = entries;
    } on ApiException catch (error) {
      if (requestId != _requestId) return;
      _error = error.message;
    } catch (_) {
      if (requestId != _requestId) return;
      _error = 'Impossible de charger l’historique.';
    } finally {
      if (requestId == _requestId) {
        _isLoading = false;
        notifyListeners();
      }
    }
  }

  /// Vide l'état en mémoire (déconnexion / changement de compte).
  ///
  /// Toute réponse encore en vol est ignorée grâce au compteur de requêtes :
  /// les données du compte précédent ne peuvent pas réapparaître.
  void clear() {
    _requestId++;
    _entries = const <HistoryEntry>[];
    _isLoading = false;
    _error = null;
    notifyListeners();
  }

  /// Scores des 7 derniers jours (du plus ancien au plus récent).
  List<DailyScore> weeklyScores() {
    final DateTime now = DateTime.now();
    final DateTime today = DateTime(now.year, now.month, now.day);
    final List<DailyScore> scores = <DailyScore>[];

    for (int offset = 6; offset >= 0; offset--) {
      final DateTime day = today.subtract(Duration(days: offset));
      final int total = _entries
          .where((HistoryEntry entry) {
            final DateTime? playedAt = entry.playedAt?.toLocal();
            if (playedAt == null) return false;
            return playedAt.year == day.year &&
                playedAt.month == day.month &&
                playedAt.day == day.day;
          })
          .fold<int>(0, (int sum, HistoryEntry entry) => sum + entry.score);
      scores.add(DailyScore(date: day, score: total));
    }

    return scores;
  }
}
