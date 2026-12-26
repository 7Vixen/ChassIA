import 'package:flutter/material.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';

/// En-tête éditorial de la liste des jeux disponibles.
class GamesHeader extends StatelessWidget {
  const GamesHeader({super.key, required this.count});

  final int count;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          'CARNET DE CHASSE',
          style: AppTypography.monoLabel(
            theme.textTheme,
            color: scheme.tertiary,
            fontSize: 10,
          ).copyWith(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: AppSpacing.xs),
        Text('Choisis ton défi', style: theme.textTheme.headlineMedium),
        const SizedBox(height: AppSpacing.xs + 2),
        Container(
          width: 26,
          height: 3,
          decoration: BoxDecoration(
            color: scheme.tertiary,
            borderRadius: BorderRadius.circular(AppRadius.pill),
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        Text(
          count > 1
              ? '$count jeux disponibles · une cible tirée par l’IA à chaque '
                    'manche.'
              : '$count jeu disponible · une cible tirée par l’IA à chaque '
                    'manche.',
          style: theme.textTheme.bodyMedium?.copyWith(
            color: scheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}
