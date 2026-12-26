import 'package:flutter/material.dart';

import '../core/theme/app_spacing.dart';
import '../core/theme/app_typography.dart';
import '../core/utils/formatters.dart';

/// Pastille étiquette affichant un nombre de points (chiffres en monospace).
class PointsBadge extends StatelessWidget {
  const PointsBadge({super.key, required this.points, this.compact = false});

  final int points;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? AppSpacing.sm : AppSpacing.md,
        vertical: compact ? 3 : AppSpacing.xs + 2,
      ),
      decoration: BoxDecoration(
        color: scheme.primaryContainer,
        borderRadius: AppRadius.pillAll,
        border: Border.all(color: scheme.tertiary.withValues(alpha: 0.45)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(
            Icons.auto_awesome,
            size: compact ? 13 : 15,
            color: scheme.tertiary,
          ),
          const SizedBox(width: AppSpacing.xs + 1),
          Text(
            Formatters.points(points),
            style: AppTypography.monoLabel(
              theme.textTheme,
              color: scheme.onPrimaryContainer,
              fontSize: compact ? 11 : 13,
            ).copyWith(fontWeight: FontWeight.w700),
          ),
        ],
      ),
    );
  }
}
