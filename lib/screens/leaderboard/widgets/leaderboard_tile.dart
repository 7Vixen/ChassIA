import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../core/utils/formatters.dart';
import '../../../models/leaderboard_entry.dart';
import '../../../widgets/app_card.dart';
import '../../../widgets/avatar_initials.dart';

/// Ligne de classement : rang, avatar, nom, points et mise en avant du joueur.
class LeaderboardTile extends StatelessWidget {
  const LeaderboardTile({super.key, required this.entry, this.index = 0});

  final LeaderboardEntry entry;
  final int index;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;
    final bool isMe = entry.isMe;
    final int rank = entry.rank > 0 ? entry.rank : index + 1;
    final (Color rankBackground, Color rankForeground) = _rankColors(
      scheme,
      rank,
    );
    final String username = entry.username.isNotEmpty
        ? '@${entry.username}'
        : 'Chasseur ChassIA';
    final Duration delay = Duration(milliseconds: (index.clamp(0, 7) * 40));

    return AppCard(
          color: isMe ? scheme.primaryContainer.withValues(alpha: 0.55) : null,
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.sm,
          ),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48),
            child: Row(
              children: <Widget>[
                Container(
                  width: 36,
                  height: 36,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: rankBackground,
                    borderRadius: AppRadius.smAll,
                  ),
                  child: Text(
                    '$rank',
                    style: theme.textTheme.labelLarge?.copyWith(
                      color: rankForeground,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                AvatarInitials(
                  initials: entry.initials,
                  radius: 20,
                  backgroundColor: isMe
                      ? scheme.primary
                      : scheme.surfaceContainerHighest,
                  foregroundColor: isMe
                      ? scheme.onPrimary
                      : scheme.onSurfaceVariant,
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Row(
                        children: <Widget>[
                          Flexible(
                            child: Text(
                              entry.displayName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.titleMedium?.copyWith(
                                color: isMe
                                    ? scheme.onPrimaryContainer
                                    : scheme.onSurface,
                              ),
                            ),
                          ),
                          if (isMe) ...<Widget>[
                            const SizedBox(width: AppSpacing.xs),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: AppSpacing.sm,
                                vertical: AppSpacing.xxs,
                              ),
                              decoration: BoxDecoration(
                                color: scheme.primary,
                                borderRadius: AppRadius.pillAll,
                              ),
                              child: Text(
                                'Moi',
                                style: theme.textTheme.labelMedium?.copyWith(
                                  color: scheme.onPrimary,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: AppSpacing.xxs),
                      Text(
                        username,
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
                ConstrainedBox(
                  constraints: const BoxConstraints(
                    maxWidth: AppSpacing.xxl * 2,
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: <Widget>[
                      Text(
                        Formatters.number(entry.totalPoints),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        'pts',
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        )
        .animate(delay: delay)
        .fadeIn(duration: const Duration(milliseconds: 260))
        .slideX(begin: 0.04, curve: Curves.easeOutCubic);
  }

  static (Color, Color) _rankColors(ColorScheme scheme, int rank) {
    return switch (rank) {
      1 => (scheme.primary, scheme.onPrimary),
      2 => (scheme.secondaryContainer, scheme.onSecondaryContainer),
      3 => (scheme.tertiaryContainer, scheme.onTertiaryContainer),
      _ => (scheme.surfaceContainerHighest, scheme.onSurfaceVariant),
    };
  }
}
