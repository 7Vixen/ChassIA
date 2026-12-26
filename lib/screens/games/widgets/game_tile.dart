import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/icon_mapper.dart';
import '../../../models/game.dart';
import '../../../widgets/app_card.dart';
import '../../../widgets/botanical_art.dart';

/// Grande carte illustrée d'un jeu (couverture de fiche de carnet), avec
/// accès à ses catégories.
class GameTile extends StatelessWidget {
  const GameTile({
    super.key,
    required this.game,
    required this.index,
    required this.onTap,
  });

  final Game game;
  final int index;
  final VoidCallback onTap;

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
    final bool isPrimary = index.isEven;
    final Color accent = isPrimary ? scheme.tertiary : scheme.secondary;
    final Color accentContainer = isPrimary
        ? scheme.primaryContainer
        : scheme.secondaryContainer;
    final bool enabled = game.available;

    return Hero(
      tag: 'game-${game.id}',
      child: Material(
        type: MaterialType.transparency,
        child: AppCard(
          onTap: enabled ? onTap : null,
          padding: EdgeInsets.zero,
          child: Opacity(
            opacity: enabled ? 1 : 0.6,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                // Bandeau illustré pastel façon couverture de fiche
                Container(
                  height: 94,
                  decoration: BoxDecoration(
                    color: accentContainer,
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(AppRadius.card - 1),
                    ),
                  ),
                  child: Stack(
                    children: <Widget>[
                      Positioned(
                        right: -10,
                        bottom: -18,
                        child: BotanicalArt(
                          motif: isPrimary
                              ? BotanicalMotif.berries
                              : BotanicalMotif.bloom,
                          size: 112,
                          opacity: 0.55,
                        ),
                      ),
                      Positioned(
                        left: AppSpacing.md,
                        top: AppSpacing.md,
                        child: Container(
                          padding: const EdgeInsets.all(AppSpacing.sm + 2),
                          decoration: BoxDecoration(
                            color: scheme.surface,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: scheme.outline),
                            boxShadow: AppShadows.soft,
                          ),
                          child: Icon(
                            appIcon(game.icon),
                            size: 26,
                            color: isPrimary
                                ? scheme.tertiary
                                : AppColors.deepForest,
                          ),
                        ),
                      ),
                      Positioned(
                        top: AppSpacing.sm + 2,
                        right: AppSpacing.sm + 2,
                        child: _GameTag(
                          label: !enabled
                              ? 'Bientôt'
                              : (isPrimary ? 'Chasse' : 'Chrono'),
                        ),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        game.name,
                        style: theme.textTheme.titleLarge,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      if (game.description.isNotEmpty) ...<Widget>[
                        const SizedBox(height: AppSpacing.xs),
                        Text(
                          game.description,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                      const SizedBox(height: AppSpacing.md),
                      Wrap(
                        spacing: AppSpacing.sm,
                        runSpacing: AppSpacing.xs,
                        children: <Widget>[
                          _MetaChip(
                            icon: Icons.timer_outlined,
                            label: '${game.timeLimitSeconds} s',
                            color: scheme.onSurfaceVariant,
                          ),
                          _MetaChip(
                            icon: Icons.bolt_rounded,
                            label: _multiplierLabel,
                            color: accent,
                          ),
                          _MetaChip(
                            icon: Icons.swap_horiz_rounded,
                            label: '${game.skipsAllowed} changements',
                            color: scheme.onSurfaceVariant,
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.md),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: <Widget>[
                          Text(
                            'Jouer',
                            style: theme.textTheme.labelLarge?.copyWith(
                              color: scheme.tertiary,
                            ),
                          ),
                          const SizedBox(width: AppSpacing.xs),
                          Icon(
                            Icons.arrow_forward_rounded,
                            size: 18,
                            color: scheme.tertiary,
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
    );
  }
}

/// Petite étiquette papier collée sur le bandeau illustré.
class _GameTag extends StatelessWidget {
  const _GameTag({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Transform.rotate(
      angle: 0.04,
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.sm,
          vertical: 3,
        ),
        decoration: BoxDecoration(
          color: theme.colorScheme.surface,
          borderRadius: BorderRadius.circular(AppRadius.pill),
          border: Border.all(
            color: theme.colorScheme.outline.withValues(alpha: 0.9),
          ),
        ),
        child: Text(
          label.toUpperCase(),
          style: AppTypography.monoLabel(
            theme.textTheme,
            color: theme.colorScheme.onSurfaceVariant,
            fontSize: 9,
          ).copyWith(fontWeight: FontWeight.w700),
        ),
      ),
    );
  }
}

class _MetaChip extends StatelessWidget {
  const _MetaChip({
    required this.icon,
    required this.label,
    required this.color,
  });

  final IconData icon;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Icon(icon, size: 15, color: color),
        const SizedBox(width: AppSpacing.xs),
        Text(
          label,
          style: AppTypography.monoLabel(
            theme.textTheme,
            color: color,
            fontSize: 10,
          ),
        ),
      ],
    );
  }
}
