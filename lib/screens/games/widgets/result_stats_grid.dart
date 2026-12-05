import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../core/utils/formatters.dart';
import '../../../models/game_result.dart';
import '../../../models/round_outcome.dart';
import '../../../widgets/stat_tile.dart';

/// Grille des statistiques de la manche (rang, points, temps, essais).
class ResultStatsGrid extends StatelessWidget {
  const ResultStatsGrid({
    super.key,
    required this.outcome,
    required this.result,
    required this.fallbackRank,
    required this.fallbackTotal,
  });

  final RoundOutcome outcome;
  final GameResult? result;
  final int fallbackRank;
  final int fallbackTotal;

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    final int rank = result?.rank ?? fallbackRank;
    final int total = result?.totalPoints ?? fallbackTotal;

    return Column(
      children: <Widget>[
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Expanded(
              child: StatTile(
                label: 'Rang',
                value: rank > 0 ? '#$rank' : '—',
                icon: Icons.leaderboard_outlined,
                accentColor: scheme.primary,
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: StatTile(
                label: 'Points totaux',
                value: Formatters.number(total),
                icon: Icons.stars_rounded,
                accentColor: scheme.primary,
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Expanded(
              child: StatTile(
                label: 'Temps',
                value: Formatters.duration(outcome.timeTaken),
                icon: Icons.timer_outlined,
                accentColor: scheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: StatTile(
                label: outcome.attempts > 1 ? 'Essais' : 'Essai',
                value: '${outcome.attempts}',
                icon: Icons.refresh_rounded,
                accentColor: scheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ],
    ).animate().fadeIn(duration: 350.ms, delay: 250.ms);
  }
}
