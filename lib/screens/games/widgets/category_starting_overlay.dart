import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../../../core/theme/app_spacing.dart';

/// Voile affiché pendant la création de la session de jeu.
class CategoryStartingOverlay extends StatelessWidget {
  const CategoryStartingOverlay({super.key, this.categoryName});

  final String? categoryName;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;

    return Positioned.fill(
      child: Stack(
        children: <Widget>[
          Positioned.fill(
            child: ModalBarrier(
              dismissible: false,
              color: scheme.scrim.withValues(alpha: 0.45),
            ),
          ),
          Center(
            child: Container(
              margin: const EdgeInsets.all(AppSpacing.lg),
              padding: const EdgeInsets.all(AppSpacing.lg),
              decoration: BoxDecoration(
                color: scheme.surface,
                borderRadius: AppRadius.lgAll,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  CircularProgressIndicator(color: scheme.primary),
                  const SizedBox(height: AppSpacing.lg),
                  Text(
                    'Préparation de la partie…',
                    style: theme.textTheme.titleMedium,
                    textAlign: TextAlign.center,
                  ),
                  if (categoryName != null) ...<Widget>[
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      categoryName!,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ],
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    'L’IA tire une cible parmi les objets disponibles.',
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ).animate().fadeIn(duration: 180.ms),
          ),
        ],
      ),
    );
  }
}
