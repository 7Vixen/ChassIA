import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/utils/formatters.dart';
import '../../../models/history_entry.dart';
import '../../../widgets/app_card.dart';

/// Ligne d'historique : cible, catégorie, date, tentatives, durée et score.
class HistoryTile extends StatelessWidget {
  const HistoryTile({
    super.key,
    required this.entry,
    this.categoryName = '',
    this.index = 0,
  });

  final HistoryEntry entry;
  final String categoryName;
  final int index;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;
    final Color statusColor = _statusColor(scheme, entry.success);
    final String target = entry.targetName.isNotEmpty
        ? entry.targetName
        : 'Cible inconnue';
    final String category = categoryName.isNotEmpty
        ? categoryName
        : _fallbackCategory(entry.categoryId);
    final String gameName = entry.gameName.trim();
    final List<String> subtitle = <String>[
      if (gameName.isNotEmpty) gameName,
      category,
      Formatters.date(entry.playedAt),
    ];
    final Duration delay = Duration(milliseconds: (index.clamp(0, 6) * 45));

    return AppCard(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: statusColor.withValues(alpha: 0.12),
                  borderRadius: AppRadius.mdAll,
                ),
                child: Icon(
                  entry.success ? Icons.check_rounded : Icons.close_rounded,
                  size: 24,
                  color: statusColor,
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      target,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleMedium,
                    ),
                    const SizedBox(height: AppSpacing.xxs),
                    Text(
                      subtitle.join(' • '),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Wrap(
                      spacing: AppSpacing.md,
                      runSpacing: AppSpacing.xs,
                      children: <Widget>[
                        _Meta(
                          icon: Icons.replay_rounded,
                          label: entry.attempts > 1
                              ? '${entry.attempts} tentatives'
                              : '${entry.attempts} tentative',
                        ),
                        _Meta(
                          icon: Icons.timer_outlined,
                          label: Formatters.seconds(entry.timeTakenSeconds),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: AppSpacing.xxl * 2),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: <Widget>[
                    Text(
                      Formatters.points(entry.score),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.labelLarge?.copyWith(
                        color: entry.success
                            ? statusColor
                            : scheme.onSurfaceVariant,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.sm,
                        vertical: AppSpacing.xxs,
                      ),
                      decoration: BoxDecoration(
                        color: statusColor.withValues(alpha: 0.12),
                        borderRadius: AppRadius.pillAll,
                      ),
                      child: Text(
                        entry.success ? 'Réussi' : 'Échec',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: statusColor,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        )
        .animate(delay: delay)
        .fadeIn(duration: const Duration(milliseconds: 280))
        .slideY(begin: 0.12, curve: Curves.easeOutCubic);
  }

  static Color _statusColor(ColorScheme scheme, bool success) {
    final Color base = success ? AppColors.success : AppColors.error;
    // Assombrit/éclaircit selon le thème pour garder un contraste lisible.
    return Color.alphaBlend(scheme.onSurface.withValues(alpha: 0.22), base);
  }

  static String _fallbackCategory(String id) {
    if (id.isEmpty) return 'Catégorie';
    if (id == 'mix') return 'Mix / Aléatoire';
    return '${id[0].toUpperCase()}${id.substring(1)}';
  }
}

class _Meta extends StatelessWidget {
  const _Meta({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Icon(icon, size: 14, color: theme.colorScheme.onSurfaceVariant),
        const SizedBox(width: AppSpacing.xxs),
        Text(
          label,
          style: theme.textTheme.labelMedium?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}
