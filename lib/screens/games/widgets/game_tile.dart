import 'package:flutter/material.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../core/utils/icon_mapper.dart';
import '../../../models/game.dart';
import '../../../widgets/app_card.dart';

/// Grande carte d'un jeu, avec accès à ses catégories.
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
    final Color accent = isPrimary ? scheme.primary : scheme.secondary;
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
            opacity: enabled ? 1 : 0.55,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Container(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: <Color>[
                        accentContainer.withValues(alpha: 0.85),
                        scheme.surface,
                      ],
                    ),
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(AppRadius.lg),
                    ),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Container(
                        padding: const EdgeInsets.all(AppSpacing.md),
                        decoration: BoxDecoration(
                          color: scheme.surface,
                          borderRadius: AppRadius.mdAll,
                        ),
                        child: Icon(
                          appIcon(game.icon),
                          size: 30,
                          color: accent,
                        ),
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Row(
                              children: <Widget>[
                                Expanded(
                                  child: Text(
                                    game.name,
                                    style: theme.textTheme.titleLarge,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                if (!enabled)
                                  _MetaChip(
                                    icon: Icons.schedule_rounded,
                                    label: 'Bientôt',
                                    color: scheme.onSurfaceVariant,
                                  ),
                              ],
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
                          ],
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Icon(
                        Icons.chevron_right_rounded,
                        color: scheme.onSurfaceVariant,
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.md,
                    AppSpacing.sm,
                    AppSpacing.md,
                    AppSpacing.md,
                  ),
                  child: Wrap(
                    spacing: AppSpacing.sm,
                    runSpacing: AppSpacing.sm,
                    crossAxisAlignment: WrapCrossAlignment.center,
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
                      Text(
                        'Jouer',
                        style: theme.textTheme.labelLarge?.copyWith(
                          color: accent,
                        ),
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
        Icon(icon, size: 16, color: color),
        const SizedBox(width: AppSpacing.xs),
        Text(label, style: theme.textTheme.labelMedium?.copyWith(color: color)),
      ],
    );
  }
}
