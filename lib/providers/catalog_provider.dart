import 'package:flutter/foundation.dart';

import '../models/game.dart';
import '../models/game_category.dart';
import '../services/api_service.dart';

/// Catalogue des jeux et catégories, chargé depuis le backend.
class CatalogProvider extends ChangeNotifier {
  CatalogProvider({required this.apiService});

  final ApiService apiService;

  List<Game> _games = const <Game>[];
  List<GameCategory> _categories = const <GameCategory>[];
  bool _isLoading = false;
  String? _error;

  List<Game> get games => _games;
  List<GameCategory> get categories => _categories;
  bool get isLoading => _isLoading;
  String? get error => _error;
  bool get isEmpty => _games.isEmpty && _categories.isEmpty;

  Future<void> load({bool force = false}) async {
    if (_isLoading) return;
    if (!force && _games.isNotEmpty && _categories.isNotEmpty) return;

    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final Future<List<Game>> gamesFuture = apiService.getGames();
      final Future<List<GameCategory>> categoriesFuture = apiService
          .getCategories();

      _games = await gamesFuture;
      _categories = await categoriesFuture;
    } on ApiException catch (error) {
      _error = error.message;
    } catch (_) {
      _error = 'Impossible de charger le catalogue.';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Game? gameById(String id) {
    for (final Game game in _games) {
      if (game.id == id) return game;
    }
    return null;
  }

  GameCategory? categoryById(String id) {
    for (final GameCategory category in _categories) {
      if (category.id == id) return category;
    }
    return null;
  }
}
