import 'package:flutter/material.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../models/game.dart';
import '../../../widgets/empty_state.dart';
import '../../../widgets/error_state.dart';
import '../../../widgets/game_card.dart';
import 'home_games_skeleton.dart';

/// Liste des jeux avec squelettes, erreur et état vide.
class HomeGamesSection extends StatelessWidget {
  const HomeGamesSection({
    super.key,
    required this.games,
    required this.isLoading,
    required this.error,
    required this.onRetry,
    required this.onOpenGame,
  });

  final List<Game> games;
  final bool isLoading;
  final String? error;
  final VoidCallback onRetry;
  final ValueChanged<Game> onOpenGame;

  @override
  Widget build(BuildContext context) {
    if (isLoading && games.isEmpty) {
      return const HomeGamesSkeleton();
    }
    if (error != null && games.isEmpty) {
      return ErrorState(
        title: 'Jeux indisponibles',
        message: error!,
        onRetry: onRetry,
      );
    }
    if (games.isEmpty) {
      return EmptyState(
        title: 'Aucun jeu disponible',
        message:
            'Le catalogue est vide pour le moment. Tirez vers le bas pour '
            'actualiser.',
        icon: Icons.videogame_asset_off_outlined,
        actionLabel: 'Réessayer',
        onAction: onRetry,
      );
    }

    return Column(
      children: <Widget>[
        for (final Game game in games)
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.sm),
            child: GameCard(game: game, onTap: () => onOpenGame(game)),
          ),
      ],
    );
  }
}
