import 'package:flutter/material.dart';

import '../../../core/theme/app_spacing.dart';

/// Rappel de la manche en cours : consigne, source des points et essais.
class GameRoundInfo extends StatelessWidget {
  const GameRoundInfo({
    super.key,
    required this.attempts,
    required this.compact,
  });

  final int attempts;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Text(
          'MANCHE EN COURS',
          style: theme.textTheme.labelMedium?.copyWith(
            color: scheme.onSurfaceVariant,
            letterSpacing: 0.8,
          ),
        ),
        const SizedBox(height: AppSpacing.xxs),
        Text(
          'Photographie la cible',
          style: compact
              ? theme.textTheme.titleMedium
              : theme.textTheme.titleLarge,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),
        const SizedBox(height: AppSpacing.xs),
        Row(
          children: <Widget>[
            Icon(Icons.verified_outlined, size: 16, color: scheme.primary),
            const SizedBox(width: AppSpacing.xs),
            Expanded(
              child: Text(
                'Chrono et points calculés par le serveur',
                style: theme.textTheme.labelMedium?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
        if (!compact) ...<Widget>[
          const SizedBox(height: AppSpacing.xs),
          Text(
            attempts == 0
                ? 'Premier essai · prends ton temps'
                : '$attempts essai(s) déjà effectué(s)',
            style: theme.textTheme.labelMedium?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
        ],
      ],
    );
  }
}
