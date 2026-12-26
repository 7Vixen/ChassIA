import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/formatters.dart';
import '../../../widgets/botanical_art.dart';

/// Carte héro « Mes points » : couverture rose poudré du carnet, compteur
/// animé, rang en étiquette papier et motif botanique en filigrane.
class PointsHeroCard extends StatelessWidget {
  const PointsHeroCard({super.key, required this.points, required this.rank});

  final int points;
  final int rank;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    const Color ink = AppColors.ink;
    final BorderRadius radius = BorderRadius.circular(AppRadius.lg);

    return DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: radius,
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: <Color>[Color(0xFFEBA9C0), Color(0xFFD98BA9)],
            ),
            border: Border.all(color: const Color(0xFFB96C8C), width: 1.2),
            boxShadow: AppShadows.medium,
          ),
          child: ClipRRect(
            borderRadius: radius,
            child: Stack(
              children: <Widget>[
                const Positioned(
                  right: -18,
                  bottom: -20,
                  child: BotanicalArt(
                    motif: BotanicalMotif.berries,
                    size: 156,
                    leafColor: AppColors.deepForest,
                    flowerColor: AppColors.paperCard,
                    opacity: 0.4,
                  ),
                ),
                Positioned(
                  top: -54,
                  right: -42,
                  child: _Ring(
                    size: 160,
                    color: AppColors.paperCard.withValues(alpha: 0.22),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Row(
                        children: <Widget>[
                          const Icon(Icons.auto_awesome, size: 16, color: ink),
                          const SizedBox(width: AppSpacing.sm),
                          Expanded(
                            child: Text(
                              'Mes points',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTypography.monoLabel(
                                theme.textTheme,
                                color: ink,
                                fontSize: 11,
                              ).copyWith(fontWeight: FontWeight.w700),
                            ),
                          ),
                          const SizedBox(width: AppSpacing.sm),
                          _RankPill(rank: rank),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.sm + 2),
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
                                          ?.copyWith(
                                            color: ink,
                                            fontSize: 46,
                                            fontWeight: FontWeight.w600,
                                          ),
                                    );
                                  },
                            ),
                            const SizedBox(width: AppSpacing.sm),
                            Padding(
                              padding: const EdgeInsets.only(
                                bottom: AppSpacing.sm + 2,
                              ),
                              child: Text(
                                'pts',
                                style: AppTypography.monoLabel(
                                  theme.textTheme,
                                  color: ink.withValues(alpha: 0.8),
                                  fontSize: 13,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        rank > 0
                            ? 'Continuez à chasser pour grimper au classement.'
                            : 'Jouez une partie pour entrer au classement.',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: ink.withValues(alpha: 0.88),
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

/// Pastille de rang affichée en étiquette papier sur la carte héro.
class _RankPill extends StatelessWidget {
  const _RankPill({required this.rank});

  final int rank;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);

    return Transform.rotate(
      angle: 0.03,
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.sm + 2,
          vertical: AppSpacing.xs + 2,
        ),
        decoration: BoxDecoration(
          color: AppColors.paperCard,
          borderRadius: BorderRadius.circular(AppRadius.pill),
          border: Border.all(
            color: AppColors.darkBrown.withValues(alpha: 0.25),
          ),
          boxShadow: AppShadows.soft,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            const Icon(
              Icons.emoji_events_outlined,
              size: 14,
              color: AppColors.deepPink,
            ),
            const SizedBox(width: AppSpacing.xs),
            Text(
              rank > 0 ? 'Rang #$rank' : 'Non classé',
              style: AppTypography.monoLabel(
                theme.textTheme,
                color: AppColors.darkBrown,
                fontSize: 10,
              ).copyWith(fontWeight: FontWeight.w700),
            ),
          ],
        ),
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
          border: Border.all(color: color, width: 1.4),
        ),
      ),
    );
  }
}
