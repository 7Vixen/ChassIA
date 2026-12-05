import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_spacing.dart';
import '../../models/game.dart';
import '../../models/game_category.dart';
import '../../providers/catalog_provider.dart';
import '../../providers/session_provider.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/error_state.dart';
import '../../widgets/section_header.dart';
import 'game_play_screen.dart';
import 'widgets/category_grid.dart';
import 'widgets/category_intro_card.dart';
import 'widgets/category_mix_card.dart';
import 'widgets/category_rules_panel.dart';
import 'widgets/category_skeleton.dart';
import 'widgets/category_starting_overlay.dart';
import 'widgets/inline_retry_banner.dart';

/// Choix de la catégorie avant de démarrer une manche.
class CategoryScreen extends StatefulWidget {
  const CategoryScreen({super.key, required this.game});

  final Game game;

  @override
  State<CategoryScreen> createState() => _CategoryScreenState();
}

class _CategoryScreenState extends State<CategoryScreen> {
  bool _starting = false;
  bool _initialLoadCompleted = false;
  GameCategory? _pendingCategory;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadCatalog());
  }

  Future<void> _loadCatalog({bool force = false}) async {
    if (!mounted) return;
    await context.read<CatalogProvider>().load(force: force);
    if (!mounted) return;
    setState(() => _initialLoadCompleted = true);
  }

  Future<void> _start(GameCategory category) async {
    if (_starting) return;

    HapticFeedback.selectionClick();
    setState(() {
      _starting = true;
      _pendingCategory = category;
    });

    final SessionProvider session = context.read<SessionProvider>();
    final bool started = await session.start(widget.game, category);
    if (!mounted) return;

    setState(() {
      _starting = false;
      _pendingCategory = null;
    });

    if (!started) {
      final String message =
          session.error ?? 'Impossible de démarrer la partie. Réessayez.';
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(message)));
      return;
    }

    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => GamePlayScreen(game: widget.game, category: category),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_starting,
      child: Scaffold(
        appBar: AppBar(
          title: Text(
            widget.game.name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        body: Consumer<CatalogProvider>(
          builder:
              (BuildContext context, CatalogProvider catalog, Widget? child) {
                final List<GameCategory> categories = catalog.categories;
                final String? error = catalog.error;
                GameCategory? mix;
                final List<GameCategory> regular = <GameCategory>[];
                for (final GameCategory category in categories) {
                  if (category.isMix) {
                    mix = category;
                  } else {
                    regular.add(category);
                  }
                }

                return Stack(
                  children: <Widget>[
                    CustomScrollView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      slivers: <Widget>[
                        SliverToBoxAdapter(
                          child: CategoryIntroCard(game: widget.game),
                        ),
                        SliverPadding(
                          padding: const EdgeInsets.fromLTRB(
                            AppSpacing.md,
                            AppSpacing.lg,
                            AppSpacing.md,
                            AppSpacing.sm,
                          ),
                          sliver: SliverToBoxAdapter(
                            child: SectionHeader(
                              title: 'Catégories',
                              subtitle:
                                  'Choisis selon l’endroit où tu te trouves.',
                              actionLabel: catalog.isLoading
                                  ? null
                                  : 'Actualiser',
                              onAction: () => _loadCatalog(force: true),
                            ),
                          ),
                        ),
                        if (categories.isEmpty &&
                            (catalog.isLoading || !_initialLoadCompleted))
                          const SliverToBoxAdapter(child: CategorySkeleton())
                        else if (error != null && categories.isEmpty)
                          SliverFillRemaining(
                            hasScrollBody: false,
                            child: ErrorState(
                              title: 'Catégories indisponibles',
                              message: error,
                              onRetry: () => _loadCatalog(force: true),
                            ),
                          )
                        else if (categories.isEmpty)
                          SliverFillRemaining(
                            hasScrollBody: false,
                            child: EmptyState(
                              title: 'Aucune catégorie disponible',
                              message:
                                  'Le serveur n’a renvoyé aucune catégorie. '
                                  'Vérifie que le backend est démarré puis '
                                  'réessaie.',
                              icon: Icons.grid_view_outlined,
                              actionLabel: 'Recharger',
                              onAction: () => _loadCatalog(force: true),
                            ),
                          )
                        else ...<Widget>[
                          if (error != null)
                            SliverPadding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: AppSpacing.md,
                              ),
                              sliver: SliverToBoxAdapter(
                                child: InlineRetryBanner(
                                  message: error,
                                  onRetry: () => _loadCatalog(force: true),
                                  margin: const EdgeInsets.only(
                                    bottom: AppSpacing.md,
                                  ),
                                ),
                              ),
                            ),
                          if (mix != null)
                            SliverPadding(
                              padding: const EdgeInsets.fromLTRB(
                                AppSpacing.md,
                                AppSpacing.xs,
                                AppSpacing.md,
                                AppSpacing.md,
                              ),
                              sliver: SliverToBoxAdapter(
                                child: CategoryMixCard(
                                  category: mix,
                                  onTap: () => _start(mix!),
                                ),
                              ),
                            ),
                          if (regular.isNotEmpty)
                            CategoryGridSliver(
                              categories: regular,
                              onTap: _start,
                            ),
                          const SliverToBoxAdapter(
                            child: SizedBox(height: AppSpacing.lg),
                          ),
                        ],
                        SliverPadding(
                          padding: const EdgeInsets.fromLTRB(
                            AppSpacing.md,
                            0,
                            AppSpacing.md,
                            AppSpacing.lg,
                          ),
                          sliver: SliverToBoxAdapter(
                            child: CategoryRulesPanel(game: widget.game),
                          ),
                        ),
                      ],
                    ),
                    if (_starting)
                      CategoryStartingOverlay(
                        categoryName: _pendingCategory?.name,
                      ),
                  ],
                );
              },
        ),
      ),
    );
  }
}
