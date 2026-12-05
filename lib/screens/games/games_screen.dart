import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_spacing.dart';
import '../../models/game.dart';
import '../../providers/catalog_provider.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/error_state.dart';
import 'category_screen.dart';
import 'widgets/game_tile.dart';
import 'widgets/games_header.dart';
import 'widgets/games_skeleton.dart';
import 'widgets/inline_retry_banner.dart';

/// Liste des jeux disponibles, chargée depuis le backend.
class GamesScreen extends StatefulWidget {
  const GamesScreen({super.key});

  @override
  State<GamesScreen> createState() => _GamesScreenState();
}

class _GamesScreenState extends State<GamesScreen> {
  bool _initialLoadCompleted = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load({bool force = false}) async {
    if (!mounted) return;
    await context.read<CatalogProvider>().load(force: force);
    if (!mounted) return;
    setState(() => _initialLoadCompleted = true);
  }

  Future<void> _openGame(Game game) async {
    if (!game.available) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Ce jeu sera disponible très bientôt.')),
      );
      return;
    }

    HapticFeedback.selectionClick();
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(builder: (_) => CategoryScreen(game: game)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Jeux'),
        actions: <Widget>[
          IconButton(
            tooltip: 'Actualiser la liste',
            onPressed: () => _load(force: true),
            icon: const Icon(Icons.refresh_rounded),
          ),
          const SizedBox(width: AppSpacing.xs),
        ],
      ),
      body: Consumer<CatalogProvider>(
        builder: (BuildContext context, CatalogProvider catalog, Widget? child) {
          final List<Game> games = catalog.games;
          final String? error = catalog.error;

          if (games.isEmpty && (catalog.isLoading || !_initialLoadCompleted)) {
            return const GamesSkeleton();
          }

          if (error != null && games.isEmpty) {
            return ErrorState(
              title: 'Impossible de charger les jeux',
              message: error,
              onRetry: () => _load(force: true),
            );
          }

          if (games.isEmpty) {
            return RefreshIndicator(
              onRefresh: () => _load(force: true),
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: AppSpacing.screenPadding,
                children: <Widget>[
                  const SizedBox(height: AppSpacing.xxl),
                  EmptyState(
                    title: 'Aucun jeu disponible',
                    message:
                        'Le serveur n’a renvoyé aucun jeu pour le moment. '
                        'Vérifie que le backend est démarré puis réessaie.',
                    icon: Icons.sports_esports_outlined,
                    actionLabel: 'Recharger',
                    onAction: () => _load(force: true),
                  ),
                ],
              ),
            );
          }

          return RefreshIndicator(
            onRefresh: () => _load(force: true),
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.md,
                AppSpacing.sm,
                AppSpacing.md,
                AppSpacing.lg,
              ),
              children: <Widget>[
                GamesHeader(count: games.length)
                    .animate()
                    .fadeIn(duration: 300.ms),
                if (error != null) ...<Widget>[
                  const SizedBox(height: AppSpacing.md),
                  InlineRetryBanner(
                    message: error,
                    onRetry: () => _load(force: true),
                  ),
                ],
                const SizedBox(height: AppSpacing.lg),
                ...List<Widget>.generate(games.length, (int index) {
                  final Game game = games[index];
                  return Padding(
                    padding: const EdgeInsets.only(bottom: AppSpacing.md),
                    child:
                        GameTile(
                              game: game,
                              index: index,
                              onTap: () => _openGame(game),
                            )
                            .animate(key: ValueKey<String>(game.id))
                            .fadeIn(
                              duration: 350.ms,
                              delay: (index * 70).ms,
                              curve: Curves.easeOut,
                            )
                            .slideY(
                              begin: 0.07,
                              end: 0,
                              duration: 350.ms,
                              delay: (index * 70).ms,
                              curve: Curves.easeOutCubic,
                            ),
                  );
                }),
                Text(
                  'Les cibles, le chrono et les points sont calculés par le '
                  'serveur. Aucune classe n’est codée en dur dans l’application.',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
              ],
            ),
          );
        },
      ),
    );
  }
}
