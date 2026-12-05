import 'package:flutter/material.dart';

/// Avatar circulaire affichant les initiales d'un joueur.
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

    return CircleAvatar(
      radius: radius,
      backgroundColor: backgroundColor ?? scheme.primaryContainer,
      foregroundColor: foregroundColor ?? scheme.onPrimaryContainer,
      child: Text(
        initials.isEmpty ? '?' : initials,
        style: theme.textTheme.titleMedium?.copyWith(
          fontSize: radius * 0.7,
          fontWeight: FontWeight.w700,
          color: foregroundColor ?? scheme.onPrimaryContainer,
        ),
      ),
    );
  }
}
