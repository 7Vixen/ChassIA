import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/icon_mapper.dart';
import '../../../models/game.dart';
import '../../../widgets/botanical_art.dart';
import '../../../widgets/paper_texture.dart';

/// Carte d'introduction du jeu choisi, façon couverture de carnet, avec ses
/// règles chiffrées.
class CategoryIntroCard extends StatelessWidget {
  const CategoryIntroCard({super.key, required this.game});

  final Game game;

  String get _multiplierLabel {
    final double value = game.scoreMultiplier;
    final String text = value == value.roundToDouble()
        ? value.toStringAsFixed(0)
        : value.toStringAsFixed(1).replaceAll('.', ',');
    return '×$text';
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;
    final BorderRadius radius = BorderRadius.circular(AppRadius.card);

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.sm,
        AppSpacing.md,
        AppSpacing.md,
      ),
      child: Hero(
        tag: 'game-${game.id}',
        child: Material(
          type: MaterialType.transparency,
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: radius,
              boxShadow: AppShadows.soft,
            ),
            child: Container(
              decoration: BoxDecoration(
                color: scheme.surface,
                borderRadius: radius,
                border: Border.all(color: scheme.outline),
              ),
              clipBehavior: Clip.antiAlias,
              child: Stack(
                children: <Widget>[
                  Positioned(
                    right: -14,
                    bottom: -24,
                    child: BotanicalArt(
                      motif: BotanicalMotif.branch,
                      size: 140,
                      opacity: 0.5,
                    ),
                  ),
                  const Positioned.fill(child: PaperGrain()),
                  Padding(
                    padding: const EdgeInsets.all(AppSpacing.md),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Container(
                              padding: const EdgeInsets.all(AppSpacing.sm + 4),
                              decoration: BoxDecoration(
                                color: scheme.primary,
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(
                                  color: scheme.tertiary.withValues(alpha: 0.6),
                                ),
                              ),
                              child: Icon(
                                appIcon(game.icon),
                                size: 28,
                                color: scheme.onPrimary,
                              ),
                            ),
                            const SizedBox(width: AppSpacing.md),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: <Widget>[
                                  Text(
                                    game.name,
                                    style: theme.textTheme.headlineMedium,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  if (game.description.isNotEmpty) ...<Widget>[
                                    const SizedBox(height: AppSpacing.xs),
                                    Text(
                                      game.description,
                                      style: theme.textTheme.bodyMedium
                                          ?.copyWith(
                                            color: scheme.onSurfaceVariant,
                                          ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.md),
                        Wrap(
                          spacing: AppSpacing.sm,
                          runSpacing: AppSpacing.sm,
                          children: <Widget>[
                            _InfoPill(
                              icon: Icons.timer_outlined,
                              label: '${game.timeLimitSeconds} s',
                            ),
                            _InfoPill(
                              icon: Icons.bolt_rounded,
                              label: _multiplierLabel,
                            ),
                            _InfoPill(
                              icon: Icons.swap_horiz_rounded,
                              label: '${game.skipsAllowed} changements',
                            ),
                            _InfoPill(
                              icon: Icons.speed_rounded,
                              label:
                                  '+${(game.speedBonusMaxRatio * 100).round()} % max',
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    ).animate().fadeIn(duration: 300.ms);
  }
}

class _InfoPill extends StatelessWidget {
  const _InfoPill({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: AppSpacing.xs + 1,
      ),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHighest,
        borderRadius: AppRadius.pillAll,
        border: Border.all(color: scheme.outline.withValues(alpha: 0.8)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(icon, size: 14, color: scheme.tertiary),
          const SizedBox(width: AppSpacing.xs),
          Text(
            label,
            style: AppTypography.monoLabel(
              theme.textTheme,
              color: scheme.onSurface,
              fontSize: 10,
            ),
          ),
        ],
      ),
    );
  }
}
