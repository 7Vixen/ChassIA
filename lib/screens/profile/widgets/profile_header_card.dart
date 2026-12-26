import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../core/utils/formatters.dart';
import '../../../models/app_user.dart';
import '../../../widgets/app_card.dart';
import '../../../widgets/botanical_art.dart';
import '../../../widgets/avatar_initials.dart';

/// Carte d'identité du joueur : avatar, nom, pseudo, points et rang.
class ProfileHeaderCard extends StatelessWidget {
  const ProfileHeaderCard({super.key, required this.user});

  final AppUser user;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;
    final Color onCard = scheme.onPrimaryContainer;
    final String username = user.username.isNotEmpty
        ? '@${user.username}'
        : 'Pseudo non défini';

    return AppCard(
          color: scheme.primaryContainer,
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Stack(
            children: <Widget>[
              const Positioned(
                right: -18,
                bottom: -32,
                child: BotanicalArt(
                  motif: BotanicalMotif.bloom,
                  size: 136,
                  opacity: 0.4,
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      AvatarInitials(
                        initials: user.initials,
                        radius: 34,
                        backgroundColor: scheme.primary,
                        foregroundColor: scheme.onPrimary,
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(
                              user.fullName,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.headlineMedium?.copyWith(
                                color: onCard,
                              ),
                            ),
                            const SizedBox(height: AppSpacing.xxs),
                            Text(
                              username,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: onCard.withValues(alpha: 0.78),
                              ),
                            ),
                            if (user.email.isNotEmpty) ...<Widget>[
                              const SizedBox(height: AppSpacing.xs),
                              Row(
                                children: <Widget>[
                                  Icon(
                                    Icons.mail_outline_rounded,
                                    size: 14,
                                    color: onCard.withValues(alpha: 0.7),
                                  ),
                                  const SizedBox(width: AppSpacing.xxs),
                                  Expanded(
                                    child: Text(
                                      user.email,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: theme.textTheme.labelMedium
                                          ?.copyWith(
                                            color: onCard.withValues(
                                              alpha: 0.7,
                                            ),
                                          ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Wrap(
                    spacing: AppSpacing.sm,
                    runSpacing: AppSpacing.sm,
                    children: <Widget>[
                      _InfoChip(
                        icon: Icons.stars_rounded,
                        label: Formatters.points(user.totalPoints),
                      ),
                      _InfoChip(
                        icon: Icons.emoji_events_rounded,
                        label: user.rank > 0
                            ? 'Rang #${user.rank}'
                            : 'Non classé',
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
        )
        .animate()
        .fadeIn(duration: const Duration(milliseconds: 420))
        .slideY(begin: 0.06, curve: Curves.easeOutCubic);
  }
}

class _InfoChip extends StatelessWidget {
  const _InfoChip({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.xs,
      ),
      decoration: BoxDecoration(
        color: scheme.surface,
        borderRadius: AppRadius.pillAll,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(icon, size: 16, color: scheme.primary),
          const SizedBox(width: AppSpacing.xs),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.labelLarge?.copyWith(
                color: scheme.onSurface,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
