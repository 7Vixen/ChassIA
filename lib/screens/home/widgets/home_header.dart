import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../widgets/avatar_initials.dart';

/// En-tête de l'accueil : salutation, avatar et rappel quotidien.
class HomeHeader extends StatelessWidget {
  const HomeHeader({
    super.key,
    required this.name,
    required this.initials,
    required this.notificationsEnabled,
    required this.onNotifications,
  });

  /// Nom complet du joueur (prénom + nom).
  final String name;
  final String initials;
  final bool notificationsEnabled;
  final VoidCallback onNotifications;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;

    return Row(
          children: <Widget>[
            Semantics(
              label: 'Avatar de $name',
              excludeSemantics: true,
              child: AvatarInitials(initials: initials, radius: 26),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    'Bonjour,',
                    style: theme.textTheme.labelLarge?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xxs),
                  Text(
                    name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.headlineMedium,
                  ),
                ],
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            IconButton.filledTonal(
              onPressed: onNotifications,
              tooltip: notificationsEnabled
                  ? 'Désactiver le rappel quotidien'
                  : 'Activer le rappel quotidien',
              icon: Icon(
                notificationsEnabled
                    ? Icons.notifications_active_rounded
                    : Icons.notifications_none_rounded,
              ),
            ),
          ],
        )
        .animate()
        .fadeIn(duration: 350.ms)
        .slideY(begin: -0.08, end: 0, curve: Curves.easeOutCubic);
  }
}
