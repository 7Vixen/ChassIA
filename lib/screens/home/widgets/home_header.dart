import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../widgets/avatar_initials.dart';

/// En-tête de l'accueil : salutation de carnet, avatar cachet et rappel.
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
                    style: AppTypography.monoLabel(
                      theme.textTheme,
                      color: scheme.onSurfaceVariant,
                      fontSize: 11,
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
            _NotifStamp(enabled: notificationsEnabled, onTap: onNotifications),
          ],
        )
        .animate()
        .fadeIn(duration: 350.ms)
        .slideY(begin: -0.08, end: 0, curve: Curves.easeOutCubic);
  }
}

/// Bouton tampon papier pour le rappel quotidien.
class _NotifStamp extends StatelessWidget {
  const _NotifStamp({required this.enabled, required this.onTap});

  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;

    return Tooltip(
      message: enabled
          ? 'Désactiver le rappel quotidien'
          : 'Activer le rappel quotidien',
      child: Semantics(
        button: true,
        label: enabled
            ? 'Désactiver le rappel quotidien'
            : 'Activer le rappel quotidien',
        child: Material(
          color: enabled ? scheme.primaryContainer : scheme.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: BorderSide(color: scheme.outline),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: SizedBox(
              width: 46,
              height: 46,
              child: Icon(
                enabled
                    ? Icons.notifications_active_outlined
                    : Icons.notifications_none_rounded,
                color: enabled
                    ? scheme.onPrimaryContainer
                    : scheme.onSurfaceVariant,
                size: 22,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
