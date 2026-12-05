import 'package:flutter/material.dart';

import '../../../core/theme/app_spacing.dart';

/// Bandeau d'erreur discret avec un bouton « Réessayer ».
class InlineRetryBanner extends StatelessWidget {
  const InlineRetryBanner({
    super.key,
    required this.message,
    required this.onRetry,
    this.margin = EdgeInsets.zero,
  });

  final String message;
  final VoidCallback onRetry;
  final EdgeInsetsGeometry margin;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;

    return Container(
      margin: margin,
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: scheme.errorContainer,
        borderRadius: AppRadius.mdAll,
      ),
      child: Row(
        children: <Widget>[
          Icon(Icons.cloud_off_outlined, color: scheme.onErrorContainer),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              message,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: scheme.onErrorContainer,
              ),
            ),
          ),
          TextButton(onPressed: onRetry, child: const Text('Réessayer')),
        ],
      ),
    );
  }
}
