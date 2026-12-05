import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/utils/formatters.dart';
import '../../../models/round_outcome.dart';

/// Détail honnête du calcul des points renvoyé par le backend.
class ResultBreakdown extends StatelessWidget {
  const ResultBreakdown({super.key, required this.outcome});

  final RoundOutcome outcome;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;

    return Container(
          padding: const EdgeInsets.all(AppSpacing.md),
          decoration: BoxDecoration(
            color: scheme.surface,
            borderRadius: AppRadius.lgAll,
            border: Border.all(color: scheme.outlineVariant),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                children: <Widget>[
                  Icon(
                    Icons.receipt_long_outlined,
                    size: 20,
                    color: scheme.onSurfaceVariant,
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Text('Détail des points', style: theme.textTheme.titleMedium),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              _BreakdownRow(
                icon: Icons.adjust_rounded,
                label: 'Points de base',
                value: outcome.success
                    ? '+${Formatters.number(outcome.basePoints)}'
                    : Formatters.number(outcome.basePoints),
                color: outcome.success
                    ? scheme.onSurface
                    : scheme.onSurfaceVariant,
              ),
              const SizedBox(height: AppSpacing.sm),
              _BreakdownRow(
                icon: Icons.bolt_rounded,
                label: 'Bonus rapidité',
                value: outcome.success
                    ? '+${Formatters.number(outcome.speedBonus)}'
                    : Formatters.number(outcome.speedBonus),
                color: outcome.success
                    ? AppColors.success
                    : scheme.onSurfaceVariant,
              ),
              const SizedBox(height: AppSpacing.sm),
              _BreakdownRow(
                icon: Icons.swap_horiz_rounded,
                label: 'Changements d’objet',
                value: outcome.skipPenalty > 0
                    ? '−${Formatters.number(outcome.skipPenalty)}'
                    : '0',
                color: outcome.skipPenalty > 0
                    ? scheme.error
                    : scheme.onSurfaceVariant,
              ),
              const SizedBox(height: AppSpacing.md),
              Divider(color: scheme.outlineVariant),
              const SizedBox(height: AppSpacing.md),
              Row(
                children: <Widget>[
                  Expanded(
                    child: Text(
                      'Total de la manche',
                      style: theme.textTheme.titleMedium,
                    ),
                  ),
                  Text(
                    Formatters.points(outcome.score),
                    style: theme.textTheme.titleLarge?.copyWith(
                      color: outcome.success
                          ? scheme.primary
                          : scheme.onSurface,
                    ),
                  ),
                ],
              ),
              if (!outcome.success) ...<Widget>[
                const SizedBox(height: AppSpacing.sm),
                Text(
                  outcome.score > 0
                      ? 'Points validés par le serveur.'
                      : 'Aucun point gagné sur cette manche.',
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ],
            ],
          ),
        )
        .animate()
        .fadeIn(duration: 350.ms, delay: 150.ms)
        .slideY(
          begin: 0.04,
          end: 0,
          duration: 350.ms,
          curve: Curves.easeOutCubic,
        );
  }
}

class _BreakdownRow extends StatelessWidget {
  const _BreakdownRow({
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
  });

  final IconData icon;
  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;

    return Row(
      children: <Widget>[
        Container(
          padding: const EdgeInsets.all(AppSpacing.xs),
          decoration: BoxDecoration(
            color: scheme.surfaceContainerHighest,
            borderRadius: AppRadius.smAll,
          ),
          child: Icon(icon, size: 16, color: scheme.onSurfaceVariant),
        ),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: Text(
            label,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
        ),
        Text(
          value,
          style: theme.textTheme.titleMedium?.copyWith(
            color: color,
            fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
          ),
        ),
      ],
    );
  }
}
