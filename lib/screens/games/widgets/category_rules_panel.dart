import 'package:flutter/material.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../models/game.dart';

/// Rappel des règles de la manche (caméra, chrono, points, changements).
class CategoryRulesPanel extends StatelessWidget {
  const CategoryRulesPanel({super.key, required this.game});

  final Game game;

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
              Icon(Icons.info_outline_rounded, color: scheme.primary),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  'Comment jouer',
                  style: theme.textTheme.titleMedium,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          _RuleRow(
            icon: Icons.photo_camera_outlined,
            text:
                'Photographie l’objet demandé avec la caméra. La galerie '
                'n’est jamais utilisée.',
          ),
          _RuleRow(
            icon: Icons.timer_outlined,
            text:
                '${game.timeLimitSeconds} secondes par manche. Le chrono du '
                'serveur fait foi.',
          ),
          _RuleRow(
            icon: Icons.swap_horiz_rounded,
            text:
                'Changer d’objet : ${game.skipsAllowed} fois maximum, '
                '${game.skipPenalty} points de pénalité.',
          ),
          _RuleRow(
            icon: Icons.bolt_rounded,
            text:
                'Bonus de rapidité : jusqu’à '
                '+${(game.speedBonusMaxRatio * 100).round()} % des points de '
                'base.',
          ),
          _RuleRow(
            icon: Icons.verified_outlined,
            text:
                'Les tentatives et les points sont calculés côté serveur, '
                'jamais sur le téléphone.',
          ),
        ],
      ),
    );
  }
}

class _RuleRow extends StatelessWidget {
  const _RuleRow({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;

    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.sm),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Icon(icon, size: 18, color: scheme.onSurfaceVariant),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              text,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
