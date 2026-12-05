import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/utils/formatters.dart';
import '../../../providers/history_provider.dart';
import '../../../widgets/loading_skeleton.dart';
import '../../../widgets/stat_tile.dart';

/// Statistiques personnelles issues de l'historique des parties.
class ProfileStatsSection extends StatelessWidget {
  const ProfileStatsSection({super.key, required this.history});

  final HistoryProvider history;

  @override
  Widget build(BuildContext context) {
    if (history.isLoading && history.entries.isEmpty) {
      return const _StatsSkeleton();
    }

    final List<Widget> tiles = <Widget>[
      StatTile(
        label: 'Parties',
        value: Formatters.number(history.gamesPlayed),
        icon: Icons.sports_esports_outlined,
      ),
      StatTile(
        label: 'Réussites',
        value: Formatters.number(history.successes),
        icon: Icons.task_alt_rounded,
        accentColor: AppColors.success,
      ),
      StatTile(
        label: 'Taux',
        value: '${(history.successRate * 100).round()} %',
        icon: Icons.percent_rounded,
      ),
    ];

    final bool largeText = MediaQuery.textScalerOf(context).scale(14) > 18;
    final bool stacked = largeText || MediaQuery.sizeOf(context).width < 360;

    final Widget statsRow = stacked
        ? Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              tiles[0],
              const SizedBox(height: AppSpacing.sm),
              tiles[1],
              const SizedBox(height: AppSpacing.sm),
              tiles[2],
            ],
          )
        : IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Expanded(child: tiles[0]),
                const SizedBox(width: AppSpacing.sm),
                Expanded(child: tiles[1]),
                const SizedBox(width: AppSpacing.sm),
                Expanded(child: tiles[2]),
              ],
            ),
          );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        statsRow,
        if (history.error != null) ...<Widget>[
          const SizedBox(height: AppSpacing.sm),
          _StatsError(
            message: history.error!,
            onRetry: () => history.load(force: true),
          ),
        ],
      ],
    );
  }
}

class _StatsSkeleton extends StatelessWidget {
  const _StatsSkeleton();

  @override
  Widget build(BuildContext context) {
    return const Card(
      child: Padding(
        padding: EdgeInsets.all(AppSpacing.md),
        child: LoadingSkeleton(lines: 3),
      ),
    );
  }
}

class _StatsError extends StatelessWidget {
  const _StatsError({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;

    return Container(
      padding: const EdgeInsets.all(AppSpacing.sm),
      decoration: BoxDecoration(
        color: scheme.errorContainer,
        borderRadius: AppRadius.mdAll,
      ),
      child: Row(
        children: <Widget>[
          Icon(
            Icons.cloud_off_outlined,
            size: 20,
            color: scheme.onErrorContainer,
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              message,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: scheme.onErrorContainer,
              ),
            ),
          ),
          TextButton(
            onPressed: onRetry,
            style: TextButton.styleFrom(
              foregroundColor: scheme.onErrorContainer,
            ),
            child: const Text('Réessayer'),
          ),
        ],
      ),
    );
  }
}
