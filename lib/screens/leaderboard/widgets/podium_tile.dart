import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/utils/formatters.dart';
import '../../../models/leaderboard_entry.dart';
import '../../../widgets/avatar_initials.dart';

/// Marche du podium pour un joueur du top 3.
class PodiumTile extends StatelessWidget {
  const PodiumTile({
    super.key,
    required this.place,
    required this.baseHeight,
    this.entry,
  });

  final int place;
  final double baseHeight;
  final LeaderboardEntry? entry;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;
    final bool first = place == 1;
    final bool isMe = entry?.isMe ?? false;
    final Color medalColor = switch (place) {
      1 => AppColors.warning,
      2 => scheme.outline,
      _ => AppColors.accent,
    };
    final String initials = entry?.initials ?? '?';
    final String name = entry?.displayName ?? 'En attente';

    return Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Icon(
              entry == null
                  ? Icons.emoji_events_outlined
                  : Icons.emoji_events_rounded,
              size: first ? 26 : 20,
              color: entry == null ? scheme.outlineVariant : medalColor,
            ),
            const SizedBox(height: AppSpacing.sm),
            Container(
              padding: EdgeInsets.all(isMe ? AppSpacing.xxs : 0),
              decoration: isMe
                  ? BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: scheme.primary, width: 2),
                    )
                  : null,
              child: AvatarInitials(
                initials: initials,
                radius: first ? 28 : 22,
                backgroundColor: first
                    ? scheme.primary
                    : scheme.surfaceContainerHighest,
                foregroundColor: first
                    ? scheme.onPrimary
                    : scheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: theme.textTheme.labelLarge?.copyWith(
                color: isMe ? scheme.primary : scheme.onSurface,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: AppSpacing.xxs),
            Text(
              entry == null ? '—' : Formatters.points(entry!.totalPoints),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: theme.textTheme.labelMedium?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
            if (isMe) ...<Widget>[
              const SizedBox(height: AppSpacing.xs),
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
            const SizedBox(height: AppSpacing.sm),
            Container(
              height: baseHeight,
              decoration: BoxDecoration(
                color: isMe || first
                    ? scheme.primaryContainer
                    : scheme.surfaceContainerHighest,
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(AppRadius.lg),
                ),
                border: isMe
                    ? Border.all(color: scheme.primary, width: 1.5)
                    : null,
              ),
              alignment: Alignment.center,
              child: Text(
                entry == null ? '—' : '#$place',
                style: theme.textTheme.headlineMedium?.copyWith(
                  color: isMe || first
                      ? scheme.onPrimaryContainer
                      : scheme.onSurfaceVariant,
                ),
              ),
            ),
          ],
        )
        .animate(delay: Duration(milliseconds: first ? 60 : 140))
        .fadeIn(duration: const Duration(milliseconds: 420))
        .slideY(begin: 0.14, curve: Curves.easeOutCubic);
  }
}
