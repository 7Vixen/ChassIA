import 'dart:async';

import 'package:flutter/foundation.dart';

import '../models/leaderboard_entry.dart';
import '../services/api_service.dart';
import '../services/firestore_service.dart';

enum LeaderboardScope { global, friends }

/// Classement général (Firestore temps réel si disponible, sinon backend)
/// et liste d'amis.
class LeaderboardProvider extends ChangeNotifier {
  LeaderboardProvider({required this.apiService, this.firestoreService});

  final ApiService apiService;
  final FirestoreService? firestoreService;

  LeaderboardScope _scope = LeaderboardScope.global;
  List<LeaderboardEntry> _entries = const <LeaderboardEntry>[];
  List<LeaderboardEntry> _friends = const <LeaderboardEntry>[];
  bool _isLoading = false;
  String? _error;
  String? _friendError;
  StreamSubscription<List<LeaderboardEntry>>? _subscription;
  int _requestId = 0;

  LeaderboardScope get scope => _scope;
  List<LeaderboardEntry> get entries => _entries;
  List<LeaderboardEntry> get friends => _friends;
  bool get isLoading => _isLoading;
  String? get error => _error;
  String? get friendError => _friendError;

  Future<void> load({LeaderboardScope? scope, bool force = false}) async {
    if (scope != null) {
      _scope = scope;
    }

    if (_scope == LeaderboardScope.friends) {
      await loadFriends();
      return;
    }

    if (_isLoading) return;
    if (!force && _entries.isNotEmpty && _subscription != null) return;

    _isLoading = true;
    _error = null;
    notifyListeners();

    final int requestId = ++_requestId;
    final Stream<List<LeaderboardEntry>>? stream = firestoreService
        ?.watchLeaderboard();

    if (stream != null) {
      await _subscription?.cancel();
      _subscription = stream.listen(
        (List<LeaderboardEntry> entries) {
          if (requestId != _requestId) return;
          _entries = entries;
          _isLoading = false;
          _error = null;
          notifyListeners();
        },
        onError: (Object error) {
          if (requestId != _requestId) return;
          _isLoading = false;
          _error = 'Classement temps réel indisponible.';
          notifyListeners();
          _loadFromApi(requestId);
        },
      );
      _isLoading = false;
      notifyListeners();
      return;
    }

    await _loadFromApi(requestId);
  }

  Future<void> _loadFromApi(int requestId) async {
    try {
      final List<LeaderboardEntry> entries = await apiService.getLeaderboard(
        scope: 'global',
      );
      if (requestId != _requestId) return;
      _entries = entries;
      _error = null;
    } on ApiException catch (error) {
      if (requestId != _requestId) return;
      _error = error.message;
    } catch (_) {
      if (requestId != _requestId) return;
      _error = 'Impossible de charger le classement.';
    } finally {
      if (requestId == _requestId) {
        _isLoading = false;
        notifyListeners();
      }
    }
  }

  Future<void> loadFriends({bool force = false}) async {
    if (_isLoading) return;
    if (!force && _friends.isNotEmpty) return;

    _scope = LeaderboardScope.friends;
    _isLoading = true;
    _friendError = null;
    notifyListeners();

    try {
      _friends = await apiService.getFriends();
    } on ApiException catch (error) {
      _friendError = error.message;
    } catch (_) {
      _friendError = 'Impossible de charger vos amis.';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> addFriend(String code) async {
    _friendError = null;
    notifyListeners();
    try {
      await apiService.addFriend(code);
      await loadFriends(force: true);
      return true;
    } on ApiException catch (error) {
      _friendError = error.message;
      notifyListeners();
      return false;
    } catch (_) {
      _friendError = 'Impossible d’ajouter cet ami.';
      notifyListeners();
      return false;
    }
  }

  /// Vide l'état et coupe le flux temps réel (déconnexion / changement de
  /// compte). Les listes, erreurs et le scope repartent de zéro.
  void clear() {
    _requestId++;
    unawaited(_subscription?.cancel());
    _subscription = null;
    _scope = LeaderboardScope.global;
    _entries = const <LeaderboardEntry>[];
    _friends = const <LeaderboardEntry>[];
    _isLoading = false;
    _error = null;
    _friendError = null;
    notifyListeners();
  }

  void setScope(LeaderboardScope scope) {
    if (_scope == scope) return;
    _scope = scope;
    notifyListeners();
    if (scope == LeaderboardScope.friends) {
      loadFriends();
    } else {
      load(force: true);
    }
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }
}
