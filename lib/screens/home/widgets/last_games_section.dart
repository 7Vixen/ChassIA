import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/utils/formatters.dart';
import '../../../models/history_entry.dart';
import '../../../widgets/app_card.dart';
import '../../../widgets/empty_state.dart';
import '../../../widgets/error_state.dart';
import '../../../widgets/loading_skeleton.dart';
import '../../../widgets/points_badge.dart';
import '../../../widgets/section_header.dart';

/// Aperçu des trois dernières parties, avec états chargement/vide/erreur.
class LastGamesSection extends StatelessWidget {
  const LastGamesSection({
    super.key,
    required this.entries,
    required this.isLoading,
    required this.error,
    required this.onRetry,
    required this.onSeeAll,
  });

  final List<HistoryEntry> entries;
  final bool isLoading;
  final String? error;
  final VoidCallback onRetry;
  final VoidCallback onSeeAll;

  @override
  Widget build(BuildContext context) {
    final bool hasEntries = entries.isNotEmpty;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        SectionHeader(
          title: 'Dernières parties',
          subtitle: hasEntries ? 'Vos dernières chasses' : null,
          actionLabel: hasEntries ? 'Voir tout' : null,
          onAction: hasEntries ? onSeeAll : null,
        ),
        const SizedBox(height: AppSpacing.md),
        if (isLoading && !hasEntries)
          const _HistorySkeleton()
        else if (error != null && !hasEntries)
          ErrorState(
            title: 'Historique indisponible',
            message: error!,
            onRetry: onRetry,
          )
        else if (!hasEntries)
          const EmptyState(
            title: 'Aucune partie pour l’instant',
            message:
                'Vos résultats apparaîtront ici après votre première chasse.',
            icon: Icons.history_rounded,
          )
        else
          AppCard(
            padding: EdgeInsets.zero,
            child: Column(
              children: <Widget>[
                for (
                  int index = 0;
                  index < entries.length;
                  index++
                ) ...<Widget>[
                  if (index > 0) const Divider(height: 1),
                  _HistoryRow(entry: entries[index]),
                ],
              ],
            ),
          ),
      ],
    );
  }
}

/// Ligne compacte d'une partie terminée.
class _HistoryRow extends StatelessWidget {
  const _HistoryRow({required this.entry});

  final HistoryEntry entry;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;
    final bool success = entry.success;
    final Color accent = success ? AppColors.success : scheme.error;
    final String title = entry.targetName.isNotEmpty
        ? entry.targetName
        : entry.gameName;

    return Padding(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Row(
        children: <Widget>[
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: accent.withValues(alpha: 0.12),
              borderRadius: AppRadius.mdAll,
            ),
            child: Icon(
              success ? Icons.check_rounded : Icons.close_rounded,
              color: accent,
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  title.isNotEmpty ? title : 'Partie terminée',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.titleMedium,
                ),
                const SizedBox(height: AppSpacing.xxs),
                Text(
                  _subtitle(entry),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          PointsBadge(points: entry.score, compact: true),
        ],
      ),
    );
  }

  String _subtitle(HistoryEntry entry) {
    final List<String> parts = <String>[
      if (entry.gameName.isNotEmpty) entry.gameName,
      if (entry.playedAt != null) Formatters.shortDate(entry.playedAt),
    ];
    return parts.isEmpty ? 'Partie terminée' : parts.join(' · ');
  }
}

/// Squelette de chargement de l'historique.
class _HistorySkeleton extends StatelessWidget {
  const _HistorySkeleton();

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;

    return Column(
      children: List<Widget>.generate(3, (int index) {
        return Padding(
          padding: const EdgeInsets.only(bottom: AppSpacing.sm),
          child: AppCard(
            child: Row(
              children: <Widget>[
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: scheme.surfaceContainerHighest,
                    borderRadius: AppRadius.mdAll,
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                const Expanded(
                  child: LoadingSkeleton(lines: 2, lineHeight: 12),
                ),
              ],
            ),
          ),
        );
      }),
    );
  }
}
