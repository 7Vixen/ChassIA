import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/utils/formatters.dart';

/// Carte héro « Mes points » avec compteur animé et rang du joueur.
class PointsHeroCard extends StatelessWidget {
  const PointsHeroCard({super.key, required this.points, required this.rank});

  final int points;
  final int rank;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    const Color foreground = AppColors.onDark;

    return ClipRRect(
          borderRadius: AppRadius.lgAll,
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: <Color>[
                  AppColors.seed,
                  Color.lerp(AppColors.seed, AppColors.accent, 0.42)!,
                ],
              ),
            ),
            child: Stack(
              children: <Widget>[
                Positioned(
                  top: -46,
                  right: -34,
                  child: _Ring(
                    size: 168,
                    color: foreground.withValues(alpha: 0.09),
                  ),
                ),
                Positioned(
                  bottom: -72,
                  right: 44,
                  child: _Ring(
                    size: 148,
                    color: foreground.withValues(alpha: 0.07),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Row(
                        children: <Widget>[
                          Icon(
                            Icons.stars_rounded,
                            size: 20,
                            color: foreground.withValues(alpha: 0.85),
                          ),
                          const SizedBox(width: AppSpacing.sm),
                          Expanded(
                            child: Text(
                              'Mes points',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.labelLarge?.copyWith(
                                color: foreground.withValues(alpha: 0.85),
                              ),
                            ),
                          ),
                          const SizedBox(width: AppSpacing.sm),
                          _RankPill(rank: rank, foreground: foreground),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.md),
                      Semantics(
                        excludeSemantics: true,
                        label: 'Total de ${Formatters.number(points)} points',
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: <Widget>[
                            TweenAnimationBuilder<int>(
                              tween: IntTween(begin: 0, end: points),
                              duration: const Duration(milliseconds: 900),
                              curve: Curves.easeOutCubic,
                              builder:
                                  (
                                    BuildContext context,
                                    int value,
                                    Widget? child,
                                  ) {
                                    return Text(
                                      Formatters.number(value),
                                      style: theme.textTheme.displayLarge
                                          ?.copyWith(color: foreground),
                                    );
                                  },
                            ),
                            const SizedBox(width: AppSpacing.sm),
                            Padding(
                              padding: const EdgeInsets.only(
                                bottom: AppSpacing.sm,
                              ),
                              child: Text(
                                'pts',
                                style: theme.textTheme.titleMedium?.copyWith(
                                  color: foreground.withValues(alpha: 0.75),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      Text(
                        rank > 0
                            ? 'Continuez à chasser pour grimper au classement.'
                            : 'Jouez une partie pour entrer au classement.',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: foreground,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        )
        .animate()
        .fadeIn(duration: 450.ms)
        .slideY(begin: 0.08, end: 0, curve: Curves.easeOutCubic);
  }
}

/// Pastille de rang affichée dans la carte héro.
class _RankPill extends StatelessWidget {
  const _RankPill({required this.rank, required this.foreground});

  final int rank;
  final Color foreground;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm,
      ),
      decoration: BoxDecoration(
        color: foreground.withValues(alpha: 0.14),
        borderRadius: AppRadius.pillAll,
        border: Border.all(color: foreground.withValues(alpha: 0.22)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(Icons.emoji_events_rounded, size: 16, color: foreground),
          const SizedBox(width: AppSpacing.xs),
          Text(
            rank > 0 ? 'Rang #$rank' : 'Non classé',
            style: theme.textTheme.labelMedium?.copyWith(
              color: foreground,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

/// Anneau décoratif dessiné en surimpression.
class _Ring extends StatelessWidget {
  const _Ring({required this.size, required this.color});

  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(color: color),
        ),
      ),
    );
  }
}
