import 'package:flutter/material.dart';

import '../../../core/theme/app_spacing.dart';

/// En-tête de la liste des jeux disponibles.
class GamesHeader extends StatelessWidget {
  const GamesHeader({super.key, required this.count});

  final int count;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text('Choisis ton défi', style: theme.textTheme.headlineMedium),
        const SizedBox(height: AppSpacing.xs),
        Text(
          count > 1
              ? '$count jeux disponibles · une cible tirée par l’IA à chaque '
                    'manche.'
              : '$count jeu disponible · une cible tirée par l’IA à chaque '
                    'manche.',
          style: theme.textTheme.bodyMedium?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}
