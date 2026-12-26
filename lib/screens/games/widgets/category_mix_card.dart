import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/icon_mapper.dart';
import '../../../models/game_category.dart';
import '../../../widgets/app_card.dart';
import '../../../widgets/botanical_art.dart';

/// Carte de la catégorie « Mix / Aléatoire », mise en avant en rose poudré.
class CategoryMixCard extends StatelessWidget {
  const CategoryMixCard({
    super.key,
    required this.category,
    required this.onTap,
  });

  final GameCategory category;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;

    return Semantics(
      button: true,
      label:
          '${category.name}, ${category.classCount} objets toutes catégories '
          'confondues.',
      child: AppCard(
        onTap: onTap,
        padding: EdgeInsets.zero,
        color: scheme.primaryContainer,
        borderColor: scheme.tertiary.withValues(alpha: 0.45),
        child: Stack(
          children: <Widget>[
            Positioned(
              right: -16,
              bottom: -20,
              child: BotanicalArt(
                motif: BotanicalMotif.berries,
                size: 120,
                opacity: 0.4,
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Row(
                children: <Widget>[
                  Container(
                    padding: const EdgeInsets.all(AppSpacing.md),
                    decoration: BoxDecoration(
                      color: scheme.primary,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: scheme.tertiary.withValues(alpha: 0.6),
                      ),
                    ),
                    child: Icon(
                      appIcon(category.icon),
                      size: 26,
                      color: scheme.onPrimary,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Row(
                          children: <Widget>[
                            Flexible(
                              child: Text(
                                category.name,
                                style: theme.textTheme.titleLarge?.copyWith(
                                  color: scheme.onPrimaryContainer,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            const SizedBox(width: AppSpacing.sm),
                            Transform.rotate(
                              angle: 0.04,
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: AppSpacing.sm,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: scheme.surface,
                                  borderRadius: AppRadius.pillAll,
                                  border: Border.all(color: scheme.outline),
                                ),
                                child: Text(
                                  'Le plus varié',
                                  style: AppTypography.monoLabel(
                                    theme.textTheme,
                                    color: scheme.onSurface,
                                    fontSize: 9,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        Text(
                          '${category.classCount} objets · toutes les catégories',
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: scheme.onPrimaryContainer.withValues(
                              alpha: 0.85,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Icon(
                    Icons.arrow_forward_rounded,
                    color: scheme.onPrimaryContainer,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    ).animate().fadeIn(duration: 300.ms, delay: 100.ms);
  }
}
