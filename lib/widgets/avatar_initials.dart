import 'package:flutter/material.dart';

import '../core/theme/app_spacing.dart';

/// Avatar circulaire façon cachet de cire : initiales en Fraunces, double
/// liseré papier/rose.
class AvatarInitials extends StatelessWidget {
  const AvatarInitials({
    super.key,
    required this.initials,
    this.radius = 24,
    this.backgroundColor,
    this.foregroundColor,
  });

  final String initials;
  final double radius;
  final Color? backgroundColor;
  final Color? foregroundColor;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;

    return Container(
      width: radius * 2,
      height: radius * 2,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: backgroundColor ?? scheme.primaryContainer,
        border: Border.all(
          color: scheme.tertiary.withValues(alpha: 0.55),
          width: 1.6,
        ),
        boxShadow: AppShadows.soft,
      ),
      child: Text(
        initials.isEmpty ? '?' : initials,
        style: theme.textTheme.titleLarge?.copyWith(
          fontSize: radius * 0.74,
          fontWeight: FontWeight.w600,
          color: foregroundColor ?? scheme.onPrimaryContainer,
        ),
      ),
    );
  }
}
