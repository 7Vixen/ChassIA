import 'package:flutter/material.dart';

import '../core/theme/app_spacing.dart';
import '../core/theme/app_typography.dart';
import '../core/utils/formatters.dart';
import '../core/utils/icon_mapper.dart';
import '../models/game_category.dart';
import 'app_card.dart';

/// Carte d'une catégorie de jeu, façon fiche botanique pastel.
class CategoryCard extends StatelessWidget {
  const CategoryCard({super.key, required this.category, this.onTap});

  final GameCategory category;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;
    final bool sage = category.id.hashCode.isEven;
    final Color tileColor = sage
        ? scheme.secondaryContainer
        : scheme.primaryContainer;
    final Color iconColor = sage
        ? scheme.onSecondaryContainer
        : scheme.onPrimaryContainer;

    return AppCard(
      onTap: onTap,
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: <Widget>[
          Row(
            children: <Widget>[
              Container(
                padding: const EdgeInsets.all(AppSpacing.sm),
                decoration: BoxDecoration(
                  color: tileColor,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: (sage ? scheme.secondary : scheme.tertiary)
                        .withValues(alpha: 0.45),
                  ),
                ),
                child: Icon(appIcon(category.icon), size: 22, color: iconColor),
              ),
              const Spacer(),
              Icon(
                Icons.auto_awesome,
                size: 13,
                color: scheme.tertiary.withValues(alpha: 0.8),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            category.name,
            style: theme.textTheme.titleMedium,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            '${category.classCount} objets · ${Formatters.points(category.pointsBase)}',
            style: AppTypography.monoLabel(
              theme.textTheme,
              color: scheme.onSurfaceVariant,
              fontSize: 10,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}
